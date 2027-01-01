! Solve three equations with three unknowns by Gaussian elimination.
! Shows whole-array arithmetic, the reason science still runs on Fortran.
program solve
    implicit none
    integer, parameter :: dp = kind(1.0d0)
    integer, parameter :: n = 3
    real(dp) :: a(n, n), b(n), x(n), a_start(n, n), b_start(n), row(n), swap
    integer :: i, j, pivot

    !  2x +  y -  z =   8
    ! -3x -  y + 2z = -11
    ! -2x +  y + 2z =  -3
    a = transpose(reshape([2.0_dp, 1.0_dp, -1.0_dp, &
                          -3.0_dp, -1.0_dp, 2.0_dp, &
                          -2.0_dp, 1.0_dp, 2.0_dp], [n, n]))
    b = [8.0_dp, -11.0_dp, -3.0_dp]
    a_start = a
    b_start = b

    do i = 1, n
        ! Move the row with the largest number in column i to the top.
        pivot = i - 1 + maxloc(abs(a(i:n, i)), dim=1)
        row = a(i, :); a(i, :) = a(pivot, :); a(pivot, :) = row
        swap = b(i); b(i) = b(pivot); b(pivot) = swap
        if (abs(a(i, i)) < 1.0e-12_dp) error stop 'no single solution'

        do j = i + 1, n
            b(j) = b(j) - b(i) * a(j, i) / a(i, i)
            a(j, :) = a(j, :) - a(i, :) * a(j, i) / a(i, i)
        end do
    end do

    do i = n, 1, -1
        x(i) = (b(i) - dot_product(a(i, i+1:n), x(i+1:n))) / a(i, i)
    end do

    print '(a, 3f8.3)', 'x, y, z =', x
    print '(a, es9.2)', 'largest error =', maxval(abs(matmul(a_start, x) - b_start))
end program solve
