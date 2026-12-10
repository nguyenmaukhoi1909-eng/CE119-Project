.data
reg_d: .word 0 # thanh ghi TR(d)
code_ptr:.word 0 #con tro code_ptr ghi vao vung code
vars:   .word 13, 25, 3, 97, 0, 0, 0, 0     # thay a, d theo tham so m cua nhom
code:   .space 512                           # vung chua ma may, toi da 128 lenh
.text
.globl main
main:  






# init: khoi tao con tro code_ptr va d 
init: 
	la   $t8, code
	sw   $t8, code_ptr
	sw   $zero, reg_d                  # d = 0
	jr   $ra

# enc_r, input: $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
#	output: $v0: ma may dang R
enc_r:
	addi $v0, $zero, 0 #opcode lenh R
	sll $v0, $v0, 5
	or $v0, $v0, $a0 #noi rs
	sll $v0, $v0, 5
	or $v0, $v0, $a1 # noi rt
	sll $v0, $v0, 5
	or $v0, $v0, $a2 # noi rd
	sll $v0, $v0, 11 # dich trai de them shamt va funct
	or $v0, $v0, $a3
	jr $ra

# enc_i, input: $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
#	output: $v0: ma may dang I
enc_i:
	move $v0, $a0 #them opcode
	sll $v0, $v0, 5
	or $v0, $v0, $a1 # them rs
	sll $v0, $v0, 5
	or $v0, $v0, $a2 # them rt
	sll $v0, $v0, 16
	andi $a3, $a3, 0xFFFF   # chi giu 16 bit thap cua immediate
	or $v0, $v0, $a3 # them immediate
	jr $ra

# emit, input: $a0 = mot lenh 32 bit
#	output: khong co; ghi lenh vao [code_ptr], code_ptr += 4
#	thay doi: $t8
emit:
	lw   $t8, code_ptr       # dia chi o nho ke tiep
	sw   $a0, 0($t8)         # ghi lenh vao vung code
	addi $t8, $t8, 4         # tang con tro len 1 lenh
	sw   $t8, code_ptr       # luu lai con tro vao o nho tiep theo cua vung code
	jr   $ra
#gen_const: Sinh l?nh n?p h?ng n vào TR(d), r?i t?ng d. Input: $a0 = n
gen_const:
	addi $sp, $sp, -4
	sw   $ra, 0($sp)
	move $a3, $a0                      # immediate = n
	lw   $t8, reg_d 		#l?y giá tr? d
	li   $t9, 15
	sub  $a2, $t9, $t8                 # rt = TR(d) = 15 - d
	li   $a0, 8                        # N?p h?ng n vào b?ng l?nh addi TR(d), $zero, n 
	li   $a1, 0                        # rs = $zero
	jal  enc_i
	move $a0, $v0
	jal  emit			# vi?t mã máy l?nh addi vào vùng code
	lw   $t8, reg_d
	addi $t8, $t8, 1                   # d++
	sw   $t8, reg_d
	lw   $ra, 0($sp)
	addi $sp, $sp, 4
	jr   $ra
#gen_var: Sinh l?nh n?p bi?n th? k t? m?ng vars vào TR(d), r?i t?ng d. Input: $a0 = k. dùng l?nh lw TR(d), 4k($a0). 
# ?o?n mã hex sinh ra trong vùng code là cho tr??ng h?p gi? ??nh $a0 ch?a m?ng vars
gen_var:
	addi $sp, $sp, -4
	sw   $ra, 0($sp)
	move $a3, $a0 
	sll $a3, $a3, 2 #immediate = n
	li $a0, 35 #opcode lw
	lw $t8, reg_d # l?y giá tr? d hi?n t?i
	li $t9, 15
	sub $a2, $t9, $t8 #rt = TR(d)
	li $a1, 4 # rs = $a0
	jal enc_i
	move $a0, $v0
	jal emit
	lw $t8, reg_d
	addi $t8, $t8, 1
	sw $t8, reg_d
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra
# gen_op: $a0 = ky tu phep toan ('+', '-', '<').
# Sinh TR(d-2) = TR(d-2) phep TR(d-1) ; d--
gen_op:
	addi $sp, $sp, -4
	sw   $ra, 0($sp)
	li   $a3, 0x20                     # funct c?a l?nh add
	beq  $a0, 43, op_go                # '+'
	li   $a3, 0x22                     # funct c?a l?nh sub
	beq  $a0, 45, op_go                # '-'
	li   $a3, 0x2A                     # funct c?a l?nh slt 
op_go:
	lw   $t8, reg_d
	li   $t9, 17
	sub  $a0, $t9, $t8                 # rs = TR(d-2) = 15 - (d-2) = 17 - d
	addi $a1, $a0, -1                  # rt = TR(d-1) = 15 - (d-1) = 16 - d
	move $a2, $a0                      # rd = TR(d-2)
	jal  enc_r
	move $a0, $v0
	jal  emit
	lw   $t8, reg_d
	addi $t8, $t8, -1                  # d--
	sw   $t8, reg_d
	lw   $ra, 0($sp)
	addi $sp, $sp, 4
	jr   $ra
# gen_end: $a0 = k. Sinh sw TR(0), 4k($a0) ; add $v0,TR(0),$zero ; jr $ra
gen_end:
	addi $sp, $sp, -4
	sw   $ra, 0($sp)
	sll  $a3, $a0, 2                   # immediate = 4k
	li   $a0, 43                       # op sw
	li   $a1, 4                        # rs = $a0
	li   $a2, 15                       # rt = TR(0) = $t7
	jal  enc_i			#sinh mã hex cho l?nh sw TR(0), 4k($a0)
	move $a0, $v0
	jal  emit
	li   $a0, 15                       # sinh l?nh add $v0, TR(0), $zero
	li   $a1, 0
	li   $a2, 2
	li   $a3, 0x20
	jal  enc_r
	move $a0, $v0
	jal  emit
	li   $a0, 31                       #sinh mã hex l?nh jr $ra
	li   $a1, 0
	li   $a2, 0
	li   $a3, 0x08
	jal  enc_r
	move $a0, $v0
	jal  emit
	lw   $ra, 0($sp)
	addi $sp, $sp, 4
	jr   $ra