// halo2voice: makes a microphone sound like voice chat on the original Xbox, live.
//
//   microphone -> 16,000 samples a second -> every second one -> codec -> decoder -> any output device
//
// The codec is Codec 2 at 3,200 bits a second. It is not the Xbox's own codec, but it works the same way and has the same
// sample rate, bit rate and frame length. README.md says where these facts come from.

#define MINIAUDIO_IMPLEMENTATION
#define MA_NO_GENERATION
#define MA_NO_ENGINE
#define MA_ENABLE_ONLY_SPECIFIC_BACKENDS
#define MA_ENABLE_WASAPI
#include "miniaudio.h"
#include "codec2.h"

#include <conio.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define INPUT_RATE 16000
#define VOICE_RATE 8000
#define INPUT_FRAME 320            // samples in 20 ms at INPUT_RATE
#define VOICE_FRAME 160            // samples in 20 ms at VOICE_RATE
#define FRAME_MS 20
#define CODE_BYTES 8               // what a frame becomes: 64 bits

// The Xbox sent nothing while nobody spoke. These are its numbers, for samples of up to 32768.
#define LOUD_TO_START 600
#define LOUD_TO_GO_ON 800
#define PAUSE_MS 200

#define MAX_WAITING VOICE_RATE     // room for a second of finished sound
#define SETTINGS_FILE "settings.txt"

static struct
{
    const char *input, *output;    // part of a device's name
    const char *file_in, *file_out;
    float gain;
    int gate;
    int choose, list;
    int seconds;                   // stop after so long; 0 is never
} options = { .gain = 1, .gate = 1 };

static void fail(const char *message)
{
    fprintf(stderr, "%s\n", message);
    exit(1);
}

// ---- the voice: what happens to each 20 ms ----

typedef struct
{
    struct CODEC2 *codec;
    int quiet_ms;
    int talking;
    int peak;                      // loudest sample of the last frame, after the gain
} Voice;

static void voice_open(Voice *voice)
{
    memset(voice, 0, sizeof *voice);
    voice->quiet_ms = PAUSE_MS + FRAME_MS;
    voice->codec = codec2_create(CODEC2_MODE_3200);
    if (!voice->codec)
        fail("The codec could not be started.");
}

static void voice_process(Voice *voice, const short in[INPUT_FRAME], short out[VOICE_FRAME])
{
    short speech[VOICE_FRAME];
    unsigned char code[CODE_BYTES];
    int peak = 0;

    // The Xbox took every second sample and had no filter for it, so the highest sounds turn into a rasp. That is kept.
    for (int i = 0; i < INPUT_FRAME; i++)
    {
        float sample = in[i] * options.gain;
        short value = sample > 32767 ? 32767 : sample < -32768 ? -32768 : (short)sample;
        if (abs(value) > peak)
            peak = abs(value);
        if (i % 2 == 0)
            speech[i / 2] = value;
    }
    voice->peak = peak;
    if (peak > (voice->talking ? LOUD_TO_GO_ON : LOUD_TO_START))
        voice->quiet_ms = 0;
    else if (voice->quiet_ms <= PAUSE_MS)
        voice->quiet_ms += FRAME_MS;
    voice->talking = voice->quiet_ms <= PAUSE_MS;

    // The codec also runs in the pauses, so that it knows the sound before a word.
    codec2_encode(voice->codec, code, speech);
    codec2_decode(voice->codec, out, code);
    if (options.gate && !voice->talking)
        memset(out, 0, VOICE_FRAME * sizeof *out);
}

// ---- live ----

static Voice live;
static short collected[INPUT_FRAME];
static int collected_count;
static ma_pcm_rb waiting;          // finished sound on its way from the microphone's thread to the output's
static atomic_int now_peak, now_talking, now_waiting, gaps, skips, device_lost;

static void on_input(ma_device *device, void *unused, const void *data, ma_uint32 count)
{
    const short *samples = data;
    (void)device, (void)unused;

    while (count > 0)
    {
        ma_uint32 part = INPUT_FRAME - collected_count;
        if (part > count)
            part = count;
        memcpy(collected + collected_count, samples, part * sizeof *samples);
        collected_count += part;
        samples += part;
        count -= part;
        if (collected_count < INPUT_FRAME)
            break;
        collected_count = 0;

        short out[VOICE_FRAME];
        voice_process(&live, collected, out);
        now_peak = live.peak;
        now_talking = live.talking;
        for (ma_uint32 done = 0; done < VOICE_FRAME;)
        {
            ma_uint32 room = VOICE_FRAME - done;
            void *to;
            if (ma_pcm_rb_acquire_write(&waiting, &room, &to) != MA_SUCCESS || room == 0)
                break;
            memcpy(to, out + done, room * sizeof *out);
            ma_pcm_rb_commit_write(&waiting, room);
            done += room;
        }
    }
}

static void take(short *out, ma_uint32 count)
{
    while (count > 0)
    {
        ma_uint32 part = count;
        void *from;
        if (ma_pcm_rb_acquire_read(&waiting, &part, &from) != MA_SUCCESS || part == 0)
            break;
        memcpy(out, from, part * sizeof *out);
        ma_pcm_rb_commit_read(&waiting, part);
        out += part;
        count -= part;
    }
}

// Two devices never run at exactly the same speed. If sound piles up, the delay would grow, so 10 ms are left out now and then,
// in a pause if there is one. If the output runs dry, it waits until a little has gathered again, and keeps 10 ms more in
// reserve from then on, because some devices ask for their sound less evenly than others.
static void on_output(ma_device *device, void *data, const void *unused, ma_uint32 count)
{
    static int running;
    static ma_uint32 least = MAX_WAITING, watched;
    const ma_uint32 step = VOICE_RATE / 100;
    static ma_uint32 reserve = VOICE_RATE / 100;
    ma_uint32 ready = ma_pcm_rb_available_read(&waiting);
    (void)device, (void)unused;       // miniaudio has already filled `data` with silence

    if (!running && ready < count + reserve)
        return;
    if (ready < count)
    {
        running = 0;
        gaps++;
        if (reserve < 6 * step)
            reserve += step;
        return;
    }
    running = 1;
    take(data, count);
    ready -= count;

    if (ready < least)
        least = ready;
    watched += count;
    if (watched >= VOICE_RATE)
    {
        now_waiting = (int)least;
        if (least >= reserve + step && (!now_talking || least >= reserve + 6 * step))
        {
            short unheard[VOICE_RATE / 100];
            take(unheard, step);
            skips++;
        }
        watched = 0;
        least = MAX_WAITING;
    }
}

static void on_change(const ma_device_notification *what)
{
    if (what->type == ma_device_notification_type_stopped)
        device_lost = 1;
}

// ---- choosing the devices ----

static int has_part(const char *name, const char *part)
{
    size_t length = strlen(part);
    for (; *name; name++)
        if (_strnicmp(name, part, length) == 0)
            return 1;
    return 0;
}

static void list_devices(const char *title, const ma_device_info *devices, ma_uint32 count)
{
    printf("\n%s\n", title);
    for (ma_uint32 i = 0; i < count; i++)
        printf("  %2u  %s\n", i + 1, devices[i].name);
}

// The device with exactly this name, or else the only one that has it as a part; -1 if there is none.
static int find_device(const ma_device_info *devices, ma_uint32 count, const char *name)
{
    int found = -1, matches = 0;
    for (ma_uint32 i = 0; i < count; i++)
    {
        if (_stricmp(devices[i].name, name) == 0)
            return (int)i;
        if (has_part(devices[i].name, name))
        {
            found = (int)i;
            matches++;
        }
    }
    return matches == 1 ? found : -1;
}

static int ask_device(const char *title, const ma_device_info *devices, ma_uint32 count)
{
    char line[32];
    list_devices(title, devices, count);
    for (;;)
    {
        printf("Type a number and press Enter: ");
        fflush(stdout);
        if (!fgets(line, sizeof line, stdin))
            fail("\nNothing chosen.");
        int number = atoi(line);
        if (number >= 1 && number <= (int)count)
            return number - 1;
    }
}

static void settings_path(char *path, size_t size)
{
    DWORD length = GetModuleFileNameA(NULL, path, (DWORD)size);
    while (length > 0 && path[length - 1] != '\\')
        length--;
    snprintf(path + length, size - length, SETTINGS_FILE);
}

static int read_settings(char input[256], char output[256])
{
    char path[MAX_PATH + 32];
    settings_path(path, sizeof path);
    FILE *file = fopen(path, "r");
    if (!file)
        return 0;
    int ok = fgets(input, 256, file) && fgets(output, 256, file);
    fclose(file);
    input[strcspn(input, "\r\n")] = output[strcspn(output, "\r\n")] = 0;
    return ok && *input && *output;
}

static void write_settings(const char *input, const char *output)
{
    char path[MAX_PATH + 32];
    settings_path(path, sizeof path);
    FILE *file = fopen(path, "w");
    if (!file)
        return;
    fprintf(file, "%s\n%s\n", input, output);
    fclose(file);
}

static int run_live(void)
{
    ma_context context;
    ma_device_info *inputs, *outputs;
    ma_uint32 input_count, output_count;
    static char saved_input[256], saved_output[256];
    int input = -1, output = -1;

    if (ma_context_init(NULL, 0, NULL, &context) != MA_SUCCESS
        || ma_context_get_devices(&context, &outputs, &output_count, &inputs, &input_count) != MA_SUCCESS)
        fail("Windows did not list its audio devices.");
    if (options.list)
    {
        list_devices("Microphones and other inputs", inputs, input_count);
        list_devices("Outputs", outputs, output_count);
        return 0;
    }

    if (!options.choose && read_settings(saved_input, saved_output))
    {
        input = find_device(inputs, input_count, saved_input);
        output = find_device(outputs, output_count, saved_output);
    }
    if (options.input && (input = find_device(inputs, input_count, options.input)) < 0)
        fail("--input must fit exactly one input. See: halo2voice --list");
    if (options.output && (output = find_device(outputs, output_count, options.output)) < 0)
        fail("--output must fit exactly one output. See: halo2voice --list");
    int asked = input < 0 || output < 0;
    if (input < 0)
        input = ask_device("Which one is your microphone?", inputs, input_count);
    if (output < 0)
        output = ask_device("Where should the voice go?", outputs, output_count);
    if (asked)
        write_settings(inputs[input].name, outputs[output].name);

    voice_open(&live);
    if (ma_pcm_rb_init(ma_format_s16, 1, MAX_WAITING, NULL, NULL, &waiting) != MA_SUCCESS)
        fail("Not enough memory.");

    ma_device microphone, speaker;
    ma_device_config config = ma_device_config_init(ma_device_type_capture);
    config.capture.pDeviceID = &inputs[input].id;
    config.capture.format = ma_format_s16;
    config.capture.channels = 1;
    config.sampleRate = INPUT_RATE;
    config.periodSizeInMilliseconds = 10;
    config.performanceProfile = ma_performance_profile_low_latency;
    config.dataCallback = on_input;
    config.notificationCallback = on_change;
    if (ma_device_init(&context, &config, &microphone) != MA_SUCCESS)
        fail("The microphone could not be opened. Is another program using it alone, or is it blocked in Windows' privacy settings?");

    config = ma_device_config_init(ma_device_type_playback);
    config.playback.pDeviceID = &outputs[output].id;
    config.playback.format = ma_format_s16;
    config.playback.channels = 1;
    config.sampleRate = VOICE_RATE;
    config.periodSizeInMilliseconds = 10;
    config.performanceProfile = ma_performance_profile_low_latency;
    config.dataCallback = on_output;
    config.notificationCallback = on_change;
    if (ma_device_init(&context, &config, &speaker) != MA_SUCCESS)
        fail("The output could not be opened.");

    printf("\nMicrophone: %s\nOutput:     %s\n", inputs[input].name, outputs[output].name);
    printf("Press Q to stop. To pick other devices, start with --choose.\n\n");
    if (ma_device_start(&speaker) != MA_SUCCESS || ma_device_start(&microphone) != MA_SUCCESS)
        fail("The devices did not start.");

    DWORD start = GetTickCount();
    while (!device_lost)
    {
        if (_kbhit() && (_getch() | 0x20) == 'q')
            break;
        if (options.seconds && GetTickCount() - start >= options.seconds * 1000u)
            break;
        int bars = now_peak * 30 / 32768;
        if (now_peak > LOUD_TO_START && bars == 0)
            bars = 1;
        printf("\r[%-30.*s] %-10s waiting %3d ms  gaps %d  skipped %d   ", bars, "##############################",
               now_peak >= 32767 ? "TOO LOUD" : now_talking ? "talking" : "silent", now_waiting * 1000 / VOICE_RATE, gaps, skips);
        fflush(stdout);
        Sleep(50);
    }
    printf("\n");
    int lost = device_lost;
    ma_device_uninit(&microphone);
    ma_device_uninit(&speaker);
    ma_context_uninit(&context);
    if (lost)
        fail("A device went away or was changed. Start halo2voice again.");
    return 0;
}

// ---- a recording instead of the microphone ----

static int run_file(void)
{
    ma_decoder_config from = ma_decoder_config_init(ma_format_s16, 1, INPUT_RATE);
    ma_encoder_config to = ma_encoder_config_init(ma_encoding_format_wav, ma_format_s16, 1, VOICE_RATE);
    ma_decoder decoder;
    ma_encoder encoder;
    Voice voice;
    short in[INPUT_FRAME], out[VOICE_FRAME];
    ma_uint64 count;
    int frames = 0;

    if (ma_decoder_init_file(options.file_in, &from, &decoder) != MA_SUCCESS)
        fail("The recording could not be read. It must be a WAV, MP3 or FLAC file.");
    if (ma_encoder_init_file(options.file_out, &to, &encoder) != MA_SUCCESS)
        fail("The new file could not be written.");
    voice_open(&voice);
    LARGE_INTEGER begin, end, second;
    QueryPerformanceFrequency(&second);
    QueryPerformanceCounter(&begin);
    for (;;)
    {
        count = 0;
        ma_decoder_read_pcm_frames(&decoder, in, INPUT_FRAME, &count);
        if (count == 0)
            break;
        memset(in + count, 0, (INPUT_FRAME - count) * sizeof *in);
        voice_process(&voice, in, out);
        if (ma_encoder_write_pcm_frames(&encoder, out, VOICE_FRAME, NULL) != MA_SUCCESS)
            fail("The new file could not be written.");
        frames++;
    }
    QueryPerformanceCounter(&end);
    ma_encoder_uninit(&encoder);
    ma_decoder_uninit(&decoder);
    codec2_destroy(voice.codec);
    if (frames == 0)
        fail("The recording is empty.");
    printf("Wrote %s: %.1f seconds of sound, %.3f ms of work for each 20 ms\n", options.file_out, frames * FRAME_MS / 1000.0,
           (end.QuadPart - begin.QuadPart) * 1000.0 / second.QuadPart / frames);
    return 0;
}

static const char usage[] =
    "halo2voice                    run live; asks for the devices the first time\n"
    "  --choose                    ask for the devices again\n"
    "  --list                      show the devices and stop\n"
    "  --input NAME --output NAME  use these devices; a part of the name is enough\n"
    "  --gain NUMBER               make the microphone louder (2 is twice) or quieter (0.5)\n"
    "  --no-gate                   send the pauses too\n"
    "  --seconds NUMBER            stop by itself\n"
    "  --file IN OUT.wav           change a recording instead of the microphone\n";

int main(int count, char **words)
{
    for (int i = 1; i < count; i++)
    {
        const char *word = words[i];
        int left = count - i - 1;
        if (!strcmp(word, "--choose"))
            options.choose = 1;
        else if (!strcmp(word, "--list"))
            options.list = 1;
        else if (!strcmp(word, "--no-gate"))
            options.gate = 0;
        else if (!strcmp(word, "--input") && left >= 1)
            options.input = words[++i];
        else if (!strcmp(word, "--output") && left >= 1)
            options.output = words[++i];
        else if (!strcmp(word, "--gain") && left >= 1 && atof(words[i + 1]) > 0)
            options.gain = (float)atof(words[++i]);
        else if (!strcmp(word, "--seconds") && left >= 1 && atoi(words[i + 1]) > 0)
            options.seconds = atoi(words[++i]);
        else if (!strcmp(word, "--file") && left >= 2)
        {
            options.file_in = words[++i];
            options.file_out = words[++i];
        }
        else
        {
            fputs(usage, stderr);
            return 2;
        }
    }
    SetConsoleOutputCP(CP_UTF8);
    return options.file_in ? run_file() : run_live();
}
