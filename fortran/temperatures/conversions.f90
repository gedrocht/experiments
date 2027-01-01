! Temperature conversions that any program in this folder can use.
module conversions
    implicit none

contains

    pure real function to_fahrenheit(celsius)
        real, intent(in) :: celsius
        to_fahrenheit = celsius * 9.0 / 5.0 + 32.0
    end function to_fahrenheit

    pure real function to_kelvin(celsius)
        real, intent(in) :: celsius
        to_kelvin = celsius + 273.15
    end function to_kelvin

end module conversions
