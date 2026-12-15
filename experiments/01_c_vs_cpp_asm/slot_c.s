	.file	"slot_c.c"
	.text
	.p2align 4
	.globl	write_c
	.type	write_c, @function
write_c:
.LFB11:
	.cfi_startproc
	andl	$1023, %esi
	movq	%rdx, (%rdi,%rsi,8)
	ret
	.cfi_endproc
.LFE11:
	.size	write_c, .-write_c
	.ident	"GCC: (GNU) 16.2.1 20260810"
	.section	.note.GNU-stack,"",@progbits
