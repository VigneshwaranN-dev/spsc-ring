	.file	"slot_cpp.cpp"
	.text
	.p2align 4
	.globl	wirte_cpp
	.type	wirte_cpp, @function
wirte_cpp:
.LFB15:
	.cfi_startproc
	andl	$1023, %esi
	movq	%rdx, (%rdi,%rsi,8)
	ret
	.cfi_endproc
.LFE15:
	.size	wirte_cpp, .-wirte_cpp
	.ident	"GCC: (GNU) 16.2.1 20260810"
	.section	.note.GNU-stack,"",@progbits
