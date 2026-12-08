.align 4
.global add
.type add, @function
add:
	entry sp, 32
	add.n a2, a2, a3
	retw.n
