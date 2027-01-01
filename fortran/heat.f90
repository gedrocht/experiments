! Heat spreading along a metal rod, drawn as text.
! The middle starts hot and both ends are kept cold.
program heat
    implicit none
    integer, parameter :: points = 60, steps = 600, steps_per_line = 50
    character(len=*), parameter :: shades = ' .:-=+*#%@'
    real :: rod(points)
    integer :: step

    rod = 0.0
    rod(points/2 - 5 : points/2 + 5) = 1.0

    call draw(0)
    do step = 1, steps
        ! Each point moves towards the average of its two neighbours.
        ! Fortran works out the whole right side before it changes rod.
        rod(2:points-1) = rod(2:points-1) &
            + 0.25 * (rod(1:points-2) - 2.0 * rod(2:points-1) + rod(3:points))
        if (mod(step, steps_per_line) == 0) call draw(step)
    end do

contains

    subroutine draw(step_number)
        integer, intent(in) :: step_number
        character(len=points) :: line
        integer :: position, shade

        do position = 1, points
            shade = 1 + nint(rod(position) * (len(shades) - 1))
            line(position:position) = shades(shade:shade)
        end do
        print '(i5, 3a)', step_number, ' |', line, '|'
    end subroutine draw

end program heat
