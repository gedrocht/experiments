! A temperature table, from a program split into two files.
! Run the whole folder:
!     ./run.sh fortran/temperatures
program main
    use conversions, only: to_fahrenheit, to_kelvin
    implicit none
    integer :: celsius

    print '(a)', 'Celsius  Fahrenheit   Kelvin'
    do celsius = -40, 100, 20
        ! i7 is an integer 7 wide, f12.1 a number 12 wide with 1 decimal.
        print '(i7, f12.1, f9.2)', celsius, &
            to_fahrenheit(real(celsius)), to_kelvin(real(celsius))
    end do
end program main
