! Solve three equations with three unknowns by Gaussian elimination.
! Shows whole-array arithmetic, the reason science still runs on Fortran.
program linear_equations
    use, intrinsic :: iso_fortran_env, only: real64
    implicit none
    integer, parameter :: unknowns = 3
    real(real64) :: coefficients(unknowns, unknowns), right_side(unknowns)
    real(real64) :: original_coefficients(unknowns, unknowns), original_right_side(unknowns)
    real(real64) :: solution(unknowns), saved_row(unknowns), saved_value, factor
    integer :: current, below, largest

    !  2x +  y -  z =   8
    ! -3x -  y + 2z = -11
    ! -2x +  y + 2z =  -3
    ! Fortran fills a matrix column by column. transpose lets us type it by row.
    coefficients = transpose(reshape([ &
         2.0_real64,  1.0_real64, -1.0_real64, &
        -3.0_real64, -1.0_real64,  2.0_real64, &
        -2.0_real64,  1.0_real64,  2.0_real64], [unknowns, unknowns]))
    right_side = [8.0_real64, -11.0_real64, -3.0_real64]
    original_coefficients = coefficients
    original_right_side = right_side

    ! Remove one unknown at a time from all the equations below it.
    do current = 1, unknowns
        ! Dividing by the largest number available keeps rounding errors small,
        ! so swap the equation that has it into the current row.
        largest = current - 1 + maxloc(abs(coefficients(current:, current)), dim=1)
        saved_row = coefficients(current, :)
        coefficients(current, :) = coefficients(largest, :)
        coefficients(largest, :) = saved_row
        saved_value = right_side(current)
        right_side(current) = right_side(largest)
        right_side(largest) = saved_value
        if (abs(coefficients(current, current)) < 1.0e-12_real64) error stop 'no single solution'

        do below = current + 1, unknowns
            factor = coefficients(below, current) / coefficients(current, current)
            coefficients(below, :) = coefficients(below, :) - factor * coefficients(current, :)
            right_side(below) = right_side(below) - factor * right_side(current)
        end do
    end do

    ! The last equation now has one unknown. Solve it, then work upwards.
    do current = unknowns, 1, -1
        solution(current) = (right_side(current) &
            - dot_product(coefficients(current, current+1:), solution(current+1:))) &
            / coefficients(current, current)
    end do

    print '(a, 3f8.3)', 'x, y, z =', solution
    print '(a, es9.2)', 'largest error =', &
        maxval(abs(matmul(original_coefficients, solution) - original_right_side))
end program linear_equations
