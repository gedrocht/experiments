--  Three workers run at the same time and share one counter.
--  Shows tasks and protected objects, which are part of the language itself.
--  The order of the lines can differ between runs. The total can't.
with Ada.Text_IO; use Ada.Text_IO;

procedure Workers is

   --  Only one task at a time can be inside Add, so no update is lost.
   protected Counter is
      procedure Add (Amount : Positive);
      function Total return Natural;
   private
      Value : Natural := 0;
   end Counter;

   protected body Counter is
      procedure Add (Amount : Positive) is
      begin
         Value := Value + Amount;
      end Add;

      function Total return Natural is (Value);
   end Counter;

   task type Worker (Number : Positive);

   task body Worker is
   begin
      for Round in 1 .. 1_000 loop
         Counter.Add (Number);
      end loop;
      Put_Line ("Worker" & Positive'Image (Number) & " is done");
   end Worker;

begin
   --  The block ends only when all three workers have ended.
   declare
      First  : Worker (1);
      Second : Worker (2);
      Third  : Worker (3);
   begin
      Put_Line ("Workers started");
   end;
   Put_Line ("Total:" & Natural'Image (Counter.Total) & " (expected 6000)");
end Workers;
