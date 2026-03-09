ORG 0x7C00 ;bootable device will be stored at this address
            ;calling this will make every action in the program relative to this address
BITS 16 ;bios will boot up using 16 bits for most devices , then after botting then change to 32 or 64 bit
;meaning we could only use ax,bx,and so on, no eax,ebx


;refer to osdev FAT filesystem details
JMP SHORT main
NOP
;MSDOS floppy disk header, BPB stands for bios parameter block
; BPB settings
bpb_oem:                    DB 'MSWIN4.1'
bpb_bytes_per_sector:       DW 512 ;512 bytes for fat12
bpb_sectors_per_cluster:    DB 1
bpb_reserved_sectors:       DW 1
bpb_fat_count:              DB 2
bpb_dir_entries_count:      DW 0E0h ;224
bpb_total_sectors:          DW 2880
bpb_media_descriptor_type:  DB 0F0h
bpb_sectors_per_fat:        DW 9 ;for fat12 & fat16 only if not leave blank by DW 0
bpb_sectors_per_track:      DW 18
bpb_heads:                  DW 2
bpb_hidden_sectors:         DD 0
bpb_large_sector_count:     DD 0

;Extended boot record EBR
ebr_drive_number:           DB 0
                            DB 0
ebr_signature:              DB 29h
ebr_volume_id:              DB 12h,34h,56h,78h ;4 bytes
ebr_volume_label:           DB '   CHAOS   ';11 bytes
ebr_system_id:              DB 'FAT12   ';8 bytes

;BOOT CODE - length in 448 bytes


main:
    MOV ax,0
    MOV ds,ax ;ds --> keep track the start address of the data segment
    MOV es,ax ;es --> set the start point of the extra segment
    MOV ss,ax ;ss --> set the start address of the stack

    MOV sp,0x7C00 ; make sure the stack , is above our code, so anything push to the stack is above our code to be utilized
                    ; our code will be below 0x7C00 btw
    MOV si, os_boot_msg
    CALL print

    ; read something from floppy disk
    ; bios should set dl to drive number
    mov [ebr_drive_number], dl ; set the memory address of ebr_drive_number as dl's value

    mov ax, 1 ; lba=1, second sector from disk
    mov cl, 1 ; 1 sector to read
    mov bx, 0x7E00 ; data should be after the bootloader, afetr 0x7c00+512bytes 
    call disk_read

    JMP .halt
    ;HLT ;will stop after receiving an interrupt, if not
    ;halt will run
.halt:
    cli ;disable interrupts, this way CPU can't get out of 'halt' state 
    hlt

floppy_error:
    mov si, msg_read_failed
    call print
    jmp wait_key_and_reboot

wait_key_and_reboot:
    mov ah, 0
    int 16h ;wait for keypress
    jmp 0FFFFh:0 ; jump to beginning of bios, will reboot



;Disk routine , may refer to https://stanislavs.org/helppc/int_13.html--> all (int 13h) bios interrupt guide


;Convert lba to chs address
;param:
; - ax: lba address
;return:
; - cx [bits 0-5]: sector number
; - cx [bits 6-15]: cylinder number
; - dh: head  number
lba_to_chs:

    ;preserve ax,dx
    push ax
    push dx 

    xor dx,dx   ;clear dx=0
    div word [bpb_sectors_per_track]; ax=lba/sector_per_track
                                    ; dx = lba%sector_per_track
    inc dx  ;dx = lba%sector_per_track + 1 = sector
    mov cx,dx   ;cx = sector

    xor dx,dx   ;clear dx=0
    div word [bpb_heads]    ; ax = lba/sector_per_track / no .of heads = cylinder/track
                            ; dx = lba/sector_per_track % no. of heads = head
    
    ;cx registers, refer to infogram CX_REGS_LBA_TO_CHS.png
    mov dh,dl ;dh = head
    mov ch,al ;ch = cylinder in lower 8 bits
    shl ah, 6;shift left 6 bits
    or cl, ah ;load the upper 2 bits to cl from ah by bitwise or

    pop ax ;pop previously of what is dx to ax
    mov dl, al ;restore dx
    pop ax ; restore ax
    ret

;Reads sectors from disk
;param:
; - ax: lba address
; - cl: no. of sectors to read (up to 128)
; - dl: drive number
; - es:bx; memory address where we store data
disk_read:

    push ax ;save regs that will be modified
    push bx
    push cx ;temporarily saved the number of sectors to read in CL
    push dx
    push di



    
    call lba_to_chs
    pop ax ;al number of sectors to read

    mov ah, 02h
    mov di, 3 ;retry count

retry_read:
    pusha ; save all regs
    stc   ; set carry flag , as some bios dont set it
    int 13h ;if carry flag is cleared, it means the disk read is successful
    jnc done_read

    ;read failed
    popa
    call disk_reset

    dec di
    test di,di
    jnz retry_read ;jump to retry if di is not zero

done_read:
    popa
    
    pop di
    pop dx
    pop cx
    pop bx
    pop ax ;pop values back from stack

    mov si, msg_read_success
    call print
    ret

; Reset disk controller
;param:
; - dl: drive number
disk_reset:
    pusha
    mov ah,0
    stc
    int 13h    ;if carry flag is cleared
    jc floppy_error
    popa
    ret

; Print Routine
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
    RET
;Messages
os_boot_msg:    DB 'Our CHAOS has booted!',0x0D,0x0A,0 ; 0x0d,0x0a is newline char \n
                                                    ;0 IS NULL TERMINATOR
msg_read_failed: DB 'Floppy disk read failed',0x0D,0x0A,0
msg_read_success: DB 'Floppy disk read success',0x0D,0x0A,0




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
