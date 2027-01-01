! Unit tests for conversions.f90.
!     ./run.sh fortran/temperatures/test_conversions.f90
program test_conversions
    use conversions, only: to_fahrenheit, to_kelvin
    implicit none
    integer :: failures = 0

    call check('water freezes, in Fahrenheit', to_fahrenheit(0.0), 32.0)
    call check('water boils, in Fahrenheit', to_fahrenheit(100.0), 212.0)
    call check('both scales meet at -40', to_fahrenheit(-40.0), -40.0)
    call check('body temperature, in Fahrenheit', to_fahrenheit(37.0), 98.6)
    call check('water freezes, in Kelvin', to_kelvin(0.0), 273.15)
    call check('absolute zero, in Kelvin', to_kelvin(-273.15), 0.0)

    print '(i0, a)', failures, ' failed'
    if (failures > 0) stop 1

contains

    subroutine check(name, actual, expected)
        character(len=*), intent(in) :: name
        real, intent(in) :: actual, expected

        ! Most fractions can't be stored exactly, so allow a tiny difference.
        if (abs(actual - expected) < 0.001) then
            print '(2a)', 'ok      ', name
        else
            print '(2a, 2(a, f0.3))', 'FAILED  ', name, ': expected ', expected, ', got ', actual
            failures = failures + 1
        end if
    end subroutine check

end program test_conversions
