ORG 0x7C00 ;bootable device will be stored at this address
            ;calling this will make every action in the program relative to this address
BITS 16 ;bios will boot up using 16 bits for most devices , then after botting then change to 32 or 64 bit
;meaning we could only use ax,bx,and so on, no eax,ebx


;refer to os dev FAT filesystem details
;JMP SHORT main
;NOP




main:
    MOV ax,0
    MOV ds,ax ;ds --> keep track the start address of the data segment
    MOV es,ax ;es --> set the start point of the extra segment
    MOV ss,ax ;ss --> set the start address of the stack

    MOV sp,0x7C00 ; make sure the stack , is above our code, so anything push to the stack is above our code to be utilized
                    ; our code will be below 0x7C00 btw
    MOV si, os_boot_msg
    CALL print

    HLT ;will stop after receiving an interrupt, if not
;halt will run
halt:
    JMP halt ;infinite loop
print:
    PUSH si
    PUSH ax
    PUSH bx
    ;to preserve the value of register si,ax,bx , by pushing it to the stack
print_loop:
    ;load a single byte(a character), from current location specified by si
    ;this will be loaded into al
    LODSB
    OR al,al ;this will check if the byte loaded onto al is 0 or not, o in this case is our null terminator
    ;jump to this branch if zero 
    JZ done_print
    
    MOV ah, 0x0E ;print character in al to screen
    MOV bh, 0; current page number/monitor, 0 if we have only one monitor
    INT 0x10 ;video interrupt , 0x80 is a software interrupt
            ;the bios will look at ah on what to do, 0x0E is called
            ;which will execute the printing of character in al to screen
    JMP print_loop
done_print:
    POP bx
    POP ax
    POP si

os_boot_msg:    DB 'Our OS has booted!',0x0D,0x0A,0 ; 0x0d,0x0a is newline char \n
                                                    ;0 IS NULL TERMINATOR

TIMES 510 - ($-$$) DB 0 ;this will write enough 0s to get to the last 2 byte
                        ;last 2 byte is where we can write the signature asking the bios to run the code above
                        ;this is assuming each block size is 512 byte, data block size of FAT12 filesystem
                        ;e.g ext4 data block size --> 1KB to 64KB, FAT32 --> 4KB
                        ;FAT stands for file allocation table
                        ; so 510 because 512 bytes -2 bytes = 510 bytes
                        ;$-$$ will give the size in bytes of our program
;$ --> memory offset of the current line
;$$ --> memmory offset of the current section/segment (of our program)

;Important concept - memory segmentation
; segment:offset  real-address
; 0x0000:0x7C00     0x7C00
; 0x0001:0x7BF0     0x7C00
; 0x0010:0x7B00     0x7C00
; 0x00C0:0x7000     0x7C00
; 0x07C0:0x0000     0x7C00
; Registers for segmentation



;the signature is AA55, a 16bit==2byte signature
DW 0AA55h ;DW write 2 bytes
