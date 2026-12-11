.data
# ==================================
# VUNG DU LIEU TV1
# ==================================
reg_d: .word 0 # thanh ghi TR(d)
code_ptr:.word 0 #con tro code_ptr ghi vao vung code
vars:   .word 13, 25, 3, 97, 0, 0, 0, 0     # thay a, d theo tham so m cua nhom
code:   .space 512                           # vung chua ma may, toi da 128 lenh

# ==================================
# VUNG DU LIEU TV2
# ==================================
src_ptr:       .word 0
source_start:  .word 0
parser_error:  .word 0
error_ptr:     .word 0
parser_op:     .word 60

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
#gen_const: Sinh lenh nap hang n vào TR(d), roi tang d. Input: $a0 = n
gen_const:
	addi $sp, $sp, -4
	sw   $ra, 0($sp)
	move $a3, $a0                      # immediate = n
	lw   $t8, reg_d 		#lay gia tri d
	li   $t9, 15
	sub  $a2, $t9, $t8                 # rt = TR(d) = 15 - d
	li   $a0, 8                        # Nap hang n vao bang lenh addi TR(d), $zero, n 
	li   $a1, 0                        # rs = $zero
	jal  enc_i
	move $a0, $v0
	jal  emit			# viet ma may lenh addi vào vùng code
	lw   $t8, reg_d
	addi $t8, $t8, 1                   # d++
	sw   $t8, reg_d
	lw   $ra, 0($sp)
	addi $sp, $sp, 4
	jr   $ra
#gen_var: Sinh lenh nap bien thu k tu mang vars vào TR(d), roi tang d. Input: $a0 = k. dùng lenh lw TR(d), 4k($a0). 
#  mã hex sinh ra trong vùng code là cho truong hop  $a0 chua mang vars
gen_var:
	addi $sp, $sp, -4
	sw   $ra, 0($sp)
	move $a3, $a0 
	sll $a3, $a3, 2 #immediate = n
	li $a0, 35 #opcode lw
	lw $t8, reg_d # lay gia tri d hien tai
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
	li   $a3, 0x20                     # funct cua lenh add
	beq  $a0, 43, op_go                # '+'
	li   $a3, 0x22                     # funct cua lenh sub
	beq  $a0, 45, op_go                # '-'
	li   $a3, 0x2A                     # funct cua lenh slt 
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
	jal  enc_i			#sinh ma hex cho lenh sw TR(0), 4k($a0)
	move $a0, $v0
	jal  emit
	li   $a0, 15                       # sinh lenh add $v0, TR(0), $zero
	li   $a1, 0
	li   $a2, 2
	li   $a3, 0x20
	jal  enc_r
	move $a0, $v0
	jal  emit
	li   $a0, 31                       #sinh mã hex lenh jr $ra
	li   $a1, 0
	li   $a2, 0
	li   $a3, 0x08
	jal  enc_r
	move $a0, $v0
	jal  emit
	lw   $ra, 0($sp)
	addi $sp, $sp, 4
	jr   $ra
# ==================================
# CAC THU TUC TV2
# ==================================

# --------------------------------------------------------------
# peek: bo qua dau cach/tab va xem ky tu hien tai.
# Input : bien src_ptr.
# Output: $v0 = ma ASCII ky tu; 0 neu gap ky tu ket thuc '\0'.
# Doi  : $t0, $t1, $t2, $v0; co the cap nhat src_ptr.
# CHU Y: peek BO QUA khoang trang nhung KHONG doc qua ky tu
#         dau tien khac khoang trang (de factor/sum/expr xu ly).
# --------------------------------------------------------------
peek:
    lw    $t0, src_ptr         # $t0 = dia chi ky tu dang xet
peek_loop:
    lbu   $t1, 0($t0)          # lay 1 byte khong dau (ma ASCII)
    li    $t2, 32              # ASCII 32 = dau cach ' '
    beq   $t1, $t2, peek_skip  # neu la dau cach thi bo qua
    li    $t2, 9               # ASCII 9 = ky tu tab '\t'
    beq   $t1, $t2, peek_skip  # neu la tab thi bo qua
    sw    $t0, src_ptr         # luu vi tri ky tu KHONG phai khoang trang
    move  $v0, $t1             # tra ve ky tu qua $v0 (KHONG qua $t0)
    jr    $ra
peek_skip:
    addiu $t0, $t0, 1          # tang con tro them 1 byte
    j     peek_loop           # kiem tra ky tu tiep theo

# --------------------------------------------------------------
# factor: number | var | '(' expr ')'
# Input : src_ptr, reg_d va cac bien trang thai Parser.
# Output: $v0=0 neu thanh cong, hoac 1/2/3 neu loi.
# Stack : 16 byte; 12($sp)=$ra, 8($sp)=$s0, 4($sp)=$s1;
#         0($sp) de du, khong dung.
# Doi  : $t*, $a0, $v0; co the cap nhat src_ptr/reg_d.
# Giu  : khoi phuc $s0, $s1, $ra va $sp truoc khi tra ve.
# E2   : error_ptr la dia chi CHU SO DAU TIEN cua so qua lon.
# E3   : error_ptr la ky tu dau cua toan hang can TR thu 9.
# --------------------------------------------------------------
factor:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)         # luu dia chi tra ve vi co jal long nhau
    sw    $s0, 8($sp)          # $s0 dung giu chi so bien/so dang doc
    sw    $s1, 4($sp)          # $s1 dung giu dia chi chu so dau tien

    jal   peek                 # ky tu hien tai duoc tra qua $v0
    li    $t0, 40              # ASCII 40 = '('
    beq   $v0, $t0, factor_open
    li    $t0, 48              # ASCII 48 = '0'
    blt   $v0, $t0, factor_var_check
    li    $t0, 57              # ASCII 57 = '9'
    ble   $v0, $t0, factor_number

factor_var_check:
    li    $t0, 97              # ASCII 97 = 'a'
    blt   $v0, $t0, factor_E1  # nho hon 'a' thi khong phai bien
    li    $t0, 104             # ASCII 104 = 'h'
    bgt   $v0, $t0, factor_E1  # lon hon 'h' thi khong hop le
    addiu $s0, $v0, -97        # doi 'a'..'h' thanh chi so bien 0..7

    lw    $t1, reg_d           # doc so thanh ghi tam DANG DUOC DUNG
    li    $t2, 8
    bge   $t1, $t2, factor_E3  # da dung 8 TR: them bien nua se bi E3

    lw    $t0, src_ptr         # lay dia chi ky tu bien
    addiu $t0, $t0, 1          # doc qua mot ky tu ten bien
    sw    $t0, src_ptr         # cap nhat con tro nguon
    move  $a0, $s0             # tham so cho TV1: chi so bien k
    jal   gen_var              # TV1 sinh lw TR(d),4k($a0); reg_d++
    li    $v0, 0               # TV2 tra 0 khi factor hop le
    j     factor_done

factor_open:
    lw    $t0, src_ptr         # dang tro den dau '('
    addiu $t0, $t0, 1          # doc qua dau '('
    sw    $t0, src_ptr
    jal   expr                 # phan tich TOAN BO bieu thuc trong ngoac
    bnez  $v0, factor_done    # neu expr bao loi, truyen nguyen ma loi len

    jal   peek                 # xem ky tu sau bieu thuc trong ngoac
    li    $t0, 41              # ASCII 41 = ')'
    bne   $v0, $t0, factor_E1  # KHONG phai ')' => loi thieu dong ngoac
    lw    $t0, src_ptr
    addiu $t0, $t0, 1          # dung la ')': doc qua dau ')'
    sw    $t0, src_ptr
    li    $v0, 0
    j     factor_done

factor_number:
    lw    $t1, reg_d           # can them 1 TR cho hang so
    li    $t2, 8
    bge   $t1, $t2, factor_E3  # da dung du 8 TR -> E3
    lw    $s1, src_ptr         # GHI NHO vi tri chu so dau tien de bao E2
    li    $s0, 0               # n = 0, bien tich luy so nguyen

factor_digit_loop:
    lw    $t0, src_ptr         # lay dia chi ky tu so hien tai
    lbu   $t1, 0($t0)          # $t1 = ma ASCII cua ky tu
    li    $t2, 48              # '0'
    blt   $t1, $t2, factor_digits_done
    li    $t2, 57              # '9'
    bgt   $t1, $t2, factor_digits_done

    addiu $t1, $t1, -48        # digit = ASCII - 48, tu 0 den 9
    # n_moi = n_cu * 10 + digit = (n << 3) + (n << 1) + digit.
    sll   $t3, $s0, 3          # 8 * n
    sll   $t4, $s0, 1          # 2 * n
    addu  $s0, $t3, $t4        # 10 * n, dung addu de khong trap
    addu  $s0, $s0, $t1        # 10 * n + digit
    li    $t2, 32767
    bgt   $s0, $t2, factor_E2  # qua gioi han: bao E2 tai CHU SO DAU
    addiu $t0, $t0, 1
    sw    $t0, src_ptr         # doc qua chu so vua xu ly
    j     factor_digit_loop

factor_digits_done:
    move  $a0, $s0             # $a0 = so thap phan vua doc duoc
    jal   gen_const            # TV1 sinh addi TR(d),$zero,n; reg_d++
    li    $v0, 0
    j     factor_done

factor_E1:
    li    $v0, 1               # E1 = sai cu phap, ky tu khong hop le
    sw    $v0, parser_error
    lw    $t0, src_ptr         # vi tri ky tu bat ngo hoac ket thuc chuoi
    sw    $t0, error_ptr
    j     factor_done
factor_E2:
    li    $v0, 2               # E2 = so nguyen lon hon 32767
    sw    $v0, parser_error
    sw    $s1, error_ptr       # cot loi tinh tu CHU SO DAU TIEN
    j     factor_done
factor_E3:
    li    $v0, 3               # E3 = can thanh ghi tam thu 9
    sw    $v0, parser_error
    lw    $t0, src_ptr         # dau toan hang khong con TR de chua
    sw    $t0, error_ptr
    j     factor_done

factor_done:
    lw    $s1, 4($sp)          # khoi phuc cac thanh ghi da luu
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16         # thu hoi dung 16 byte stack
    jr    $ra                  # giu nguyen $v0 de tra trang thai

# --------------------------------------------------------------
# sum: factor { ('+' | '-') factor }
# Input : cac bien trang thai Parser.
# Output: $v0=0/E1/E2/E3.
# Stack : 16 byte; 12($sp)=$ra, 8($sp)=$s0;
#         cac o 0,4($sp) khong dung.
# Doi  : $t*, $a0, $v0; co the cap nhat src_ptr/reg_d.
# $s0  : giu dau '+'/'-' qua loi goi jal factor.
# Tinh theo thu tu trai -> phai: a-b-c => a b - c -.
# --------------------------------------------------------------
sum:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    jal   factor               # phan tich factor dau tien (toan hang trai)
    bnez  $v0, sum_done       # factor loi thi tra loi len tren
sum_loop:
    jal   peek                 # xem toan tu ke tiep, khong doc qua
    li    $t0, 43              # ASCII 43 = '+'
    beq   $v0, $t0, sum_found
    li    $t0, 45              # ASCII 45 = '-'
    bne   $v0, $t0, sum_success  # khong phai + hoac -: sum ket thuc
sum_found:
    move  $s0, $v0             # nho toan tu vi factor se ghi de $v0
    lw    $t0, src_ptr
    addiu $t0, $t0, 1          # doc qua toan tu '+' hoac '-'
    sw    $t0, src_ptr
    jal   factor               # phan tich toan hang ben phai
    bnez  $v0, sum_done       # neu loi, KHONG goi gen_op
    move  $a0, $s0             # $a0 = ma ASCII toan tu da nho
    jal   gen_op               # TV1 sinh add/sub va reg_d--
    j     sum_loop             # con '+'/'-' thi tiep tuc lap
sum_success:
    li    $v0, 0               # da phan tich xong mot sum hop le
sum_done:
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16
    jr    $ra

# --------------------------------------------------------------
# expr: sum { OP sum }, OP = '<' voi m=3.
# Input : cac bien trang thai Parser, parser_op=60.
# Output: $v0=0/E1/E2/E3.
# Stack : 16 byte; 12($sp)=$ra, 8($sp)=$s0.
# Doi  : $t*, $a0, $v0; co the cap nhat src_ptr/reg_d.
# $s0  : giu toan tu OP qua loi goi jal sum.
# Cac toan tu '<' cung tang uu tien ket hop TU TRAI SANG PHAI.
# Vi du: 1<2<3 -> (1<2)<3 (khong phai 1<(2<3)).
# --------------------------------------------------------------
expr:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    jal   sum                  # phan tich sum ben trai
    bnez  $v0, expr_done      # neu sum loi thi tra loi
expr_loop:
    jal   peek                 # xem ky tu ke tiep
    lw    $t0, parser_op       # OP cua nhom m=3 la ASCII '<'=60
    bne   $v0, $t0, expr_success # khong phai OP: expr ket thuc
    move  $s0, $v0             # nho toan tu qua jal sum
    lw    $t0, src_ptr
    addiu $t0, $t0, 1          # doc qua '<'
    sw    $t0, src_ptr
    jal   sum                  # phan tich sum ben phai (uu tien +,-)
    bnez  $v0, expr_done      # neu loi, KHONG goi gen_op
    move  $a0, $s0
    jal   gen_op               # TV1 sinh slt TR(d-2),TR(d-2),TR(d-1)
    j     expr_loop            # cho phep nhieu '<' lien tiep
expr_success:
    li    $v0, 0
expr_done:
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16
    jr    $ra
