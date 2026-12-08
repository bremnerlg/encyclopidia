.align 4
	.global	add
	.type	add, @function
add:
	entry	sp, 32
	add.n	a2, a2, a3
	retw.n

.align 4
	.global	mul
	.type	mul, @function
mul:
	entry	sp, 32
	mull	a2, a2, a3
	retw.n

.align 4
	.global	test
	.type	test, @function
test:
	entry	sp, 32
	mull	a8, a2, a3
	add.n	a2, a2, a3
	add.n	a2, a2, a8
	retw.n
