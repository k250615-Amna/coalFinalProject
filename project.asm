INCLUDE Irvine32.inc

KIND_BAD     EQU 0
KIND_REG     EQU 1
KIND_IMM     EQU 2
KIND_MEM     EQU 3
KIND_CL      EQU 4

OPC_MOV      EQU 1
OPC_ADD      EQU 2
OPC_SUB      EQU 3
OPC_CMP      EQU 4
OPC_AND      EQU 5
OPC_OR       EQU 6
OPC_XOR      EQU 7
OPC_INC      EQU 8
OPC_DEC      EQU 9
OPC_NOT      EQU 10
OPC_MUL      EQU 11
OPC_DIV      EQU 12
OPC_SHL      EQU 13
OPC_SHR      EQU 14
OPC_SAL      EQU 15
OPC_SAR      EQU 16

MNEM_COUNT   EQU 16
MNEM_SIZE    EQU 5
MEM_SIZE     EQU 16
CMD_MAX      EQU 63

.data
simRegs      WORD 4 DUP(0)
simMem       WORD MEM_SIZE DUP(0)
flagZF       DWORD 0
flagSF       DWORD 0
flagCF       DWORD 0
flagOF       DWORD 0

regNames     BYTE "AX = ",0,"BX = ",0,"CX = ",0,"DX = ",0

cmdBuf       BYTE 64 DUP(0)
mnemBuf      BYTE 64 DUP(0)
tok1Buf      BYTE 64 DUP(0)
tok2Buf      BYTE 64 DUP(0)

mnemTable    BYTE "MOV",0,0
             BYTE "ADD",0,0
             BYTE "SUB",0,0
             BYTE "CMP",0,0
             BYTE "AND",0,0
             BYTE "OR",0,0,0
             BYTE "XOR",0,0
             BYTE "INC",0,0
             BYTE "DEC",0,0
             BYTE "NOT",0,0
             BYTE "MUL",0,0
             BYTE "DIV",0,0
             BYTE "SHL",0,0
             BYTE "SHR",0,0
             BYTE "SAL",0,0
             BYTE "SAR",0,0

curOpc       DWORD 0
kind1        DWORD 0
val1         DWORD 0
kind2        DWORD 0
val2         DWORD 0
mnemIdx      DWORD 0

msgBanner    BYTE "=====================================================",0Dh,0Ah
             BYTE " Mini Assembly Instruction Interpreter (MASM)",0Dh,0Ah
             BYTE " Group 11: Amna Saad (25k-0615), Roshni Vikram (25k-0907)",0Dh,0Ah
             BYTE "=====================================================",0Dh,0Ah,0
msgMenu      BYTE 0Dh,0Ah,"---------------- MAIN MENU ----------------",0Dh,0Ah
             BYTE " 1. Enter and execute instruction",0Dh,0Ah
             BYTE " 2. View simulated CPU state",0Dh,0Ah
             BYTE " 3. Reset simulated CPU state",0Dh,0Ah
             BYTE " 4. Exit",0Dh,0Ah
             BYTE "Choice: ",0
msgPrompt    BYTE "Enter instruction (e.g. MOV AX, 5): ",0
msgDone      BYTE "OK  ",0
msgBadChoice BYTE "Invalid menu choice. Please enter 1-4.",0Dh,0Ah,0
msgReset     BYTE "Simulated CPU state has been reset.",0Dh,0Ah,0
msgBye       BYTE "Goodbye!",0Dh,0Ah,0

errEmpty     BYTE "Error: empty command.",0Dh,0Ah,0
errUnknown   BYTE "Error: unsupported instruction: ",0
errMissing   BYTE "Error: missing operand.",0Dh,0Ah,0
errSyntax    BYTE "Error: bad format (wrong operand count or extra text).",0Dh,0Ah,0
errBadOp     BYTE "Error: invalid operand (use AX-DX, a number, or [0]-[15]): ",0
errImmDest   BYTE "Error: destination cannot be an immediate value.",0Dh,0Ah,0
errMemMem    BYTE "Error: both operands cannot be memory.",0Dh,0Ah,0
errNeedRM    BYTE "Error: operand must be a register or memory, not a number.",0Dh,0Ah,0
errCL        BYTE "Error: CL can only be used as a shift count.",0Dh,0Ah,0
errCount     BYTE "Error: shift count must be a number 0-255 or CL.",0Dh,0Ah,0
errDivZero   BYTE "Error: division by zero.",0Dh,0Ah,0
errDivOvf    BYTE "Error: divide overflow (quotient does not fit in 16 bits).",0Dh,0Ah,0

msgRegHdr    BYTE "Registers:",0Dh,0Ah,0
msgFlagHdr   BYTE "Flags:",0Dh,0Ah,0
msgMemHdr    BYTE "Memory:",0Dh,0Ah,0
msgHexOpen   BYTE "   (hex ",0
msgHexClose  BYTE ")",0
msgZF        BYTE "ZF=",0
msgSF        BYTE " SF=",0
msgCF        BYTE " CF=",0
msgOF        BYTE " OF=",0
msgMOpen     BYTE "M[",0
msgMMid      BYTE "]=",0
msgSep       BYTE "  ",0
msgPipe      BYTE " | ",0

.code

main PROC
    mov  edx, OFFSET msgBanner
    call WriteString
    call ResetCPU

menuLoop:
    call ShowMenu
    call ReadMenuChoice
    cmp  al, '1'
    je   doEnter
    cmp  al, '2'
    je   doView
    cmp  al, '3'
    je   doReset
    cmp  al, '4'
    je   doExit
    mov  edx, OFFSET msgBadChoice
    call ShowError
    jmp  menuLoop

doEnter:
    call EnterAndExecute
    jmp  menuLoop
doView:
    call ShowState
    jmp  menuLoop
doReset:
    call ResetCPU
    mov  edx, OFFSET msgReset
    call WriteString
    jmp  menuLoop
doExit:
    mov  edx, OFFSET msgBye
    call WriteString
    exit
main ENDP

ShowMenu PROC
    mov  edx, OFFSET msgMenu
    call WriteString
    ret
ShowMenu ENDP

ReadMenuChoice PROC
    call ReadChar
    call WriteChar
    call Crlf
    ret
ReadMenuChoice ENDP

ShowError PROC
    push eax
    mov  eax, lightRed
    call SetTextColor
    call WriteString
    mov  eax, white
    call SetTextColor
    pop  eax
    ret
ShowError ENDP

EnterAndExecute PROC
    mov  edx, OFFSET msgPrompt
    call WriteString
    mov  edx, OFFSET cmdBuf
    mov  ecx, CMD_MAX
    call ReadString
    mov  edx, OFFSET cmdBuf
    call ProcessCommand
    ret
EnterAndExecute ENDP

GetToken PROC
    push eax
gt_skip:
    cmp  BYTE PTR [esi], ' '
    jne  gt_copy
    inc  esi
    jmp  gt_skip
gt_copy:
    mov  al, [esi]
    cmp  al, 0
    je   gt_done
    cmp  al, ','
    je   gt_done
    cmp  al, ' '
    je   gt_done
    mov  [edi], al
    inc  esi
    inc  edi
    jmp  gt_copy
gt_done:
    mov  BYTE PTR [edi], 0
gt_trail:
    cmp  BYTE PTR [esi], ' '
    jne  gt_ret
    inc  esi
    jmp  gt_trail
gt_ret:
    pop  eax
    ret
GetToken ENDP

ParseNumber PROC
    push ebx
    push ecx
    xor  eax, eax
    xor  ecx, ecx
    xor  ebx, ebx
    cmp  BYTE PTR [esi], '-'
    jne  pn_loop
    mov  ecx, 1
    inc  esi
pn_loop:
    mov  dh, [esi]
    cmp  dh, dl
    je   pn_end
    cmp  dh, '0'
    jb   pn_bad
    cmp  dh, '9'
    ja   pn_bad
    imul eax, 10
    push edx
    movzx edx, dh
    sub  edx, '0'
    add  eax, edx
    pop  edx
    inc  ebx
    inc  esi
    cmp  eax, 65535
    ja   pn_bad
    jmp  pn_loop
pn_end:
    cmp  ebx, 0
    je   pn_bad
    cmp  ecx, 0
    je   pn_ok
    neg  eax
    cmp  eax, -32768
    jl   pn_bad
pn_ok:
    and  eax, 0FFFFh
    clc
    pop  ecx
    pop  ebx
    ret
pn_bad:
    stc
    pop  ecx
    pop  ebx
    ret
ParseNumber ENDP

ClassifyOperand PROC
    push ecx
    push edx
    push esi
    mov  cl, [esi]
    cmp  cl, '['
    je   co_mem
    cmp  cl, 'A'
    jb   co_num
    cmp  cl, 'Z'
    ja   co_num
    cmp  cl, 'C'
    jne  co_reg
    cmp  BYTE PTR [esi+1], 'L'
    jne  co_reg
    cmp  BYTE PTR [esi+2], 0
    jne  co_reg
    mov  eax, KIND_CL
    xor  ebx, ebx
    jmp  co_done
co_reg:
    cmp  BYTE PTR [esi+1], 'X'
    jne  co_bad
    cmp  BYTE PTR [esi+2], 0
    jne  co_bad
    cmp  cl, 'D'
    ja   co_bad
    movzx ebx, cl
    sub  ebx, 'A'
    mov  eax, KIND_REG
    jmp  co_done
co_num:
    mov  dl, 0
    call ParseNumber
    jc   co_bad
    mov  ebx, eax
    mov  eax, KIND_IMM
    jmp  co_done
co_mem:
    inc  esi
    mov  dl, ']'
    call ParseNumber
    jc   co_bad
    cmp  BYTE PTR [esi+1], 0
    jne  co_bad
    cmp  eax, MEM_SIZE-1
    ja   co_bad
    mov  ebx, eax
    mov  eax, KIND_MEM
    jmp  co_done
co_bad:
    mov  eax, KIND_BAD
    xor  ebx, ebx
co_done:
    pop  esi
    pop  edx
    pop  ecx
    ret
ClassifyOperand ENDP

ProcessCommand PROC
    push edx
    INVOKE Str_ucase, edx
    pop  esi

    mov  edi, OFFSET mnemBuf
    call GetToken
    cmp  mnemBuf[0], 0
    je   pc_empty
    push esi
    mov  mnemIdx, 0
pc_find:
    cmp  mnemIdx, MNEM_COUNT
    jae  pc_unknown
    mov  eax, mnemIdx
    imul eax, MNEM_SIZE
    add  eax, OFFSET mnemTable
    INVOKE Str_compare, ADDR mnemBuf, eax
    je   pc_found
    inc  mnemIdx
    jmp  pc_find
pc_found:
    pop  esi
    mov  eax, mnemIdx
    inc  eax
    mov  curOpc, eax

    mov  edi, OFFSET tok1Buf
    call GetToken
    cmp  tok1Buf[0], 0
    je   pc_missing

    mov  kind2, KIND_IMM
    mov  val2, 0

    cmp  curOpc, OPC_XOR
    jbe  pc_second
    cmp  curOpc, OPC_DIV
    jbe  pc_oneop

pc_second:
    cmp  BYTE PTR [esi], 0
    je   pc_missing
    cmp  BYTE PTR [esi], ','
    jne  pc_syntax
    inc  esi
    mov  edi, OFFSET tok2Buf
    call GetToken
    cmp  tok2Buf[0], 0
    je   pc_missing
    cmp  BYTE PTR [esi], 0
    jne  pc_syntax

    mov  esi, OFFSET tok1Buf
    call ClassifyOperand
    mov  kind1, eax
    mov  val1, ebx
    cmp  eax, KIND_BAD
    je   pc_bad1
    mov  esi, OFFSET tok2Buf
    call ClassifyOperand
    mov  kind2, eax
    mov  val2, ebx
    cmp  eax, KIND_BAD
    je   pc_bad2

    cmp  kind1, KIND_CL
    je   pc_cl
    cmp  kind1, KIND_IMM
    je   pc_immdest
    cmp  curOpc, OPC_XOR
    ja   pc_shiftchk
    cmp  kind2, KIND_CL
    je   pc_cl
    cmp  kind1, KIND_MEM
    jne  pc_run
    cmp  kind2, KIND_MEM
    je   pc_memmem
    jmp  pc_run
pc_shiftchk:
    cmp  kind2, KIND_CL
    je   pc_run
    cmp  kind2, KIND_IMM
    jne  pc_count
    cmp  val2, 255
    ja   pc_count

pc_run:
    call ExecuteInstruction
    cmp  eax, 0
    je   pc_ret
    mov  edx, OFFSET msgDone
    call WriteString
    call ShowRegsLine
pc_ret:
    ret

pc_oneop:
    cmp  BYTE PTR [esi], 0
    jne  pc_syntax
    mov  esi, OFFSET tok1Buf
    call ClassifyOperand
    mov  kind1, eax
    mov  val1, ebx
    cmp  eax, KIND_BAD
    je   pc_bad1
    cmp  eax, KIND_IMM
    je   pc_needrm
    cmp  eax, KIND_CL
    je   pc_cl
    jmp  pc_run

pc_empty:
    mov  edx, OFFSET errEmpty
    call ShowError
    ret
pc_unknown:
    pop  esi
    mov  edx, OFFSET errUnknown
    call ShowError
    mov  edx, OFFSET mnemBuf
    call WriteString
    call Crlf
    ret
pc_missing:
    mov  edx, OFFSET errMissing
    call ShowError
    ret
pc_syntax:
    mov  edx, OFFSET errSyntax
    call ShowError
    ret
pc_bad1:
    mov  edx, OFFSET errBadOp
    call ShowError
    mov  edx, OFFSET tok1Buf
    call WriteString
    call Crlf
    ret
pc_bad2:
    mov  edx, OFFSET errBadOp
    call ShowError
    mov  edx, OFFSET tok2Buf
    call WriteString
    call Crlf
    ret
pc_immdest:
    mov  edx, OFFSET errImmDest
    call ShowError
    ret
pc_memmem:
    mov  edx, OFFSET errMemMem
    call ShowError
    ret
pc_needrm:
    mov  edx, OFFSET errNeedRM
    call ShowError
    ret
pc_cl:
    mov  edx, OFFSET errCL
    call ShowError
    ret
pc_count:
    mov  edx, OFFSET errCount
    call ShowError
    ret
ProcessCommand ENDP

ResetCPU PROC
    push eax
    push ecx
    push edi
    cld
    xor  eax, eax
    mov  edi, OFFSET simRegs
    mov  ecx, LENGTHOF simRegs
    rep  stosw
    mov  edi, OFFSET simMem
    mov  ecx, LENGTHOF simMem
    rep  stosw
    mov  flagZF, 0
    mov  flagSF, 0
    mov  flagCF, 0
    mov  flagOF, 0
    pop  edi
    pop  ecx
    pop  eax
    ret
ResetCPU ENDP

GetValue PROC
    cmp  eax, KIND_REG
    je   gv_reg
    cmp  eax, KIND_MEM
    je   gv_mem
    cmp  eax, KIND_CL
    je   gv_cl
    mov  eax, ebx
    and  eax, 0FFFFh
    ret
gv_reg:
    movzx eax, WORD PTR simRegs[ebx*2]
    ret
gv_mem:
    movzx eax, WORD PTR simMem[ebx*2]
    ret
gv_cl:
    movzx eax, BYTE PTR simRegs[4]
    ret
GetValue ENDP

SaveFlags PROC
    push ebx
    mov  ebx, eax
    and  ebx, 1
    mov  flagCF, ebx
    mov  ebx, eax
    shr  ebx, 6
    and  ebx, 1
    mov  flagZF, ebx
    mov  ebx, eax
    shr  ebx, 7
    and  ebx, 1
    mov  flagSF, ebx
    mov  ebx, eax
    shr  ebx, 11
    and  ebx, 1
    mov  flagOF, ebx
    pop  ebx
    ret
SaveFlags ENDP

SaveFlagsCO PROC
    push ebx
    mov  ebx, eax
    and  ebx, 1
    mov  flagCF, ebx
    mov  ebx, eax
    shr  ebx, 11
    and  ebx, 1
    mov  flagOF, ebx
    pop  ebx
    ret
SaveFlagsCO ENDP

ExecuteInstruction PROC
    mov  eax, kind2
    mov  ebx, val2
    call GetValue
    mov  esi, eax
    mov  eax, kind1
    mov  ebx, val1
    call GetValue
    mov  ecx, eax
    mov  eax, curOpc
    cmp  eax, OPC_SHL
    jae  ex_shift
    cmp  eax, OPC_MUL
    jae  ex_muldiv
    cmp  eax, OPC_MOV
    je   ex_mov
    cmp  eax, OPC_ADD
    je   ex_add
    cmp  eax, OPC_SUB
    je   ex_sub
    cmp  eax, OPC_CMP
    je   ex_cmp
    cmp  eax, OPC_AND
    je   ex_and
    cmp  eax, OPC_OR
    je   ex_or
    cmp  eax, OPC_XOR
    je   ex_xor
    cmp  eax, OPC_INC
    je   ex_inc
    cmp  eax, OPC_DEC
    je   ex_dec
    cmp  eax, OPC_NOT
    je   ex_not
    jmp  ex_ok

ex_cmp:
    cmp  cx, si
    pushfd
    pop  eax
    call SaveFlags
    jmp  ex_ok
ex_mov:
    mov  ecx, esi
    jmp  ex_store
ex_add:
    add  cx, si
    pushfd
    pop  eax
    call SaveFlags
    jmp  ex_store
ex_sub:
    sub  cx, si
    pushfd
    pop  eax
    call SaveFlags
    jmp  ex_store
ex_and:
    and  cx, si
    pushfd
    pop  eax
    call SaveFlags
    jmp  ex_store
ex_or:
    or   cx, si
    pushfd
    pop  eax
    call SaveFlags
    jmp  ex_store
ex_xor:
    xor  cx, si
    pushfd
    pop  eax
    call SaveFlags
    jmp  ex_store
ex_inc:
    push flagCF
    inc  cx
    pushfd
    pop  eax
    call SaveFlags
    pop  flagCF
    jmp  ex_store
ex_dec:
    push flagCF
    dec  cx
    pushfd
    pop  eax
    call SaveFlags
    pop  flagCF
    jmp  ex_store
ex_not:
    not  cx
    jmp  ex_store

ex_muldiv:
    mov  esi, ecx
    call ExecMulDiv
    ret

ex_shift:
    mov  edx, ecx
    mov  ecx, esi
    and  ecx, 31
    jz   ex_ok
    mov  eax, curOpc
    cmp  eax, OPC_SHL
    je   sh_shl
    cmp  eax, OPC_SAL
    je   sh_shl
    cmp  eax, OPC_SHR
    je   sh_shr
    sar  dx, cl
    jmp  sh_flags
sh_shl:
    shl  dx, cl
    jmp  sh_flags
sh_shr:
    shr  dx, cl
sh_flags:
    pushfd
    pop  eax
    call SaveFlags
    mov  ecx, edx

ex_store:
    mov  eax, kind1
    mov  ebx, val1
    cmp  eax, KIND_REG
    jne  ex_mem
    mov  WORD PTR simRegs[ebx*2], cx
    jmp  ex_ok
ex_mem:
    mov  WORD PTR simMem[ebx*2], cx
ex_ok:
    mov  eax, 1
    ret
ExecuteInstruction ENDP

ExecMulDiv PROC
    cmp  curOpc, OPC_DIV
    je   md_div

    movzx eax, WORD PTR simRegs[0]
    mul  si
    mov  WORD PTR simRegs[0], ax
    mov  WORD PTR simRegs[6], dx
    pushfd
    pop  eax
    call SaveFlagsCO
    mov  eax, 1
    ret

md_div:
    cmp  si, 0
    je   md_divzero
    movzx eax, WORD PTR simRegs[0]
    movzx edx, WORD PTR simRegs[6]
    shl  edx, 16
    or   eax, edx
    movzx ecx, si
    xor  edx, edx
    div  ecx
    cmp  eax, 65535
    ja   md_overflow
    mov  WORD PTR simRegs[0], ax
    mov  WORD PTR simRegs[6], dx
    mov  eax, 1
    ret
md_divzero:
    mov  edx, OFFSET errDivZero
    call ShowError
    xor  eax, eax
    ret
md_overflow:
    mov  edx, OFFSET errDivOvf
    call ShowError
    xor  eax, eax
    ret
ExecMulDiv ENDP

ShowFlags PROC
    mov  edx, OFFSET msgZF
    call WriteString
    mov  eax, flagZF
    call WriteDec
    mov  edx, OFFSET msgSF
    call WriteString
    mov  eax, flagSF
    call WriteDec
    mov  edx, OFFSET msgCF
    call WriteString
    mov  eax, flagCF
    call WriteDec
    mov  edx, OFFSET msgOF
    call WriteString
    mov  eax, flagOF
    call WriteDec
    call Crlf
    ret
ShowFlags ENDP

ShowRegsLine PROC
    mov  esi, 0
rl_loop:
    cmp  esi, 4
    jae  rl_done
    mov  edx, OFFSET regNames
    mov  eax, esi
    imul eax, 6
    add  edx, eax
    call WriteString
    movzx eax, WORD PTR simRegs[esi*2]
    call WriteDec
    mov  edx, OFFSET msgSep
    call WriteString
    inc  esi
    jmp  rl_loop
rl_done:
    mov  edx, OFFSET msgPipe
    call WriteString
    call ShowFlags
    ret
ShowRegsLine ENDP

ShowState PROC
    mov  edx, OFFSET msgRegHdr
    call WriteString
    mov  esi, 0
ss_reg:
    cmp  esi, 4
    jae  ss_flags
    mov  edx, OFFSET regNames
    mov  eax, esi
    imul eax, 6
    add  edx, eax
    call WriteString
    movzx eax, WORD PTR simRegs[esi*2]
    call WriteDec
    mov  edx, OFFSET msgHexOpen
    call WriteString
    movzx eax, WORD PTR simRegs[esi*2]
    mov  ebx, 2
    call WriteHexB
    mov  edx, OFFSET msgHexClose
    call WriteString
    call Crlf
    inc  esi
    jmp  ss_reg

ss_flags:
    mov  edx, OFFSET msgFlagHdr
    call WriteString
    call ShowFlags

    mov  edx, OFFSET msgMemHdr
    call WriteString
    mov  esi, 0
ss_mem:
    cmp  esi, MEM_SIZE
    jae  ss_done
    mov  edx, OFFSET msgMOpen
    call WriteString
    mov  eax, esi
    call WriteDec
    mov  edx, OFFSET msgMMid
    call WriteString
    movzx eax, WORD PTR simMem[esi*2]
    call WriteDec
    mov  edx, OFFSET msgSep
    call WriteString
    lea  eax, [esi+1]
    test eax, 3
    jnz  ss_next
    call Crlf
ss_next:
    inc  esi
    jmp  ss_mem
ss_done:
    ret
ShowState ENDP

END main
