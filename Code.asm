.data
buf:    .word 0x2002002A        # addi $v0, $zero, 42
        .word 0x03E00008        # jr   $ra
.text
.globl main
main:   la      $t9, buf
        jalr    $t9             # goi thu tuc tai dia chi trong $t9
        move    $a0, $v0
        li      $v0, 1
        syscall
        li      $v0, 10
        syscall