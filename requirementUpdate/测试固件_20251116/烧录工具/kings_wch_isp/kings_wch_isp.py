#!python
#from asyncio.windows_events import NULL
from urllib import response
import serial
import os

import time
import logging
from intelhex import IntelHex
#from progress.bar import ChargingBar

import struct

import getopt
import sys

import random

import wch_chip_config

def download_exit(str):
    print(str);
    sys.stdout.flush()
    sys.exit()    
def str_to_int(str_name,str):
    if(len(str)>2):
        if((str[0:2] == '0x') or (str[0:2] == '0X') ):
            try:
                return int(str,16)
            except:
                download_exit("%s value is not vailed"%str_name)
        else:
            try:
                return int(str)
            except:
                download_exit("%s value is not vailed"%str_name)
    else:
        try:
            return int(str)
        except:
            download_exit("%s value is not vailed"%str_name)
    sys.stdout.flush()
    sys.exit()   

def str_to_float(str_name,str):
    try:
        return float(str)
    except:
        download_exit("%s value is not vailed"%str_name)
    sys.stdout.flush()
    sys.exit()   

        
serial_port =       ""
baudrate            = 115200
baudrate_try        = 2000000
baudrate_coe        = 1.0

code_flash_file     = ""
data_flash_file     = ""



mtu                 = 64
mtu_user            = 0
isp_mode            = 0
isp_mode_str        = ["uart->uart","uart->usb"]

code_erase_length   = 8
code_erase_all      = False
code_erase_needed   = False
code_write_last_empty_needed = True

data_erase_length   = 0
data_erase_all      = False
data_erase_needed   = False

verify_mode         = False
verify_ignore       = False

chip_famliy     = 0
chip_id         = 0
chip_string     = ""

bin_length      = 0
bin_start_addr  = 0
bin_end_addr    = 0

power_off_time      = 100
power_on_wait_time  = 10
uart_try_time       = 80
end_with_hardreboot = 0

iap_config      = 0
isp_config      = 0
chip_config     = 0

debug_level = 0

VERSION = '1.5.9'
USAGE = '''kings_wch_isp ch57x ch58x ch59x isp tool.
Usage:
    kings_wch_isp.exe [options] FILE

Options:
    -h,         --help                help of this tool
    -V,         --version             version of this tool
    
    -c [file],  --codeflash [file]    code flash file,intlel hex or binary file
    -d [file],  --dataflash [file]    data flash file,intlel hex or binary file
    
    -e [int],   --erase [int]         erase code flash in KBytes
    -E,         --eraseall            erase whole codeflash  



    -w [int],   --wipe [int]          wipe data flash in KBytes
    -W,         --wipeall             wipe whole data flash
    
    -v,         --verify              verify mode 
                --verify_ignore       ignore verify 

    -p [uart],  --port [uart]         serial port
                --baudrate [int]      basic baudrate            
                --baudratetry [int]   baudrate try to exchange
                --baudratecoe [float] baudrate coefficient [0.1-5.0],1.0 default,

        --power_off_time [int]        power off time in ms, 100ms default
        --power_on_wait_time [int]    power on time before send in ms,10 ms default
        --uart_try_time  [int]        reset time in ms,80ms default
    
        --iap_config  [hex]           for iap or user option config
        --chip_config [hex]           for chip config,like #RST enable,etc 
        --isp_config  [hex]           for isp config,like boot pin
        
        --mtu                         default 64 both usb and uart, (64-256] for uart only
                                      multiples of 8

        --isp_mode [int]              0,default, for uart->uart
                                      1 for uart->usb ,mtu force to 64

        --debug                       debug mode ,dump send and read message


    
Example:
    kings_wch_isp -p COM12 -E                   # erase whole codeflash
    kings_wch_isp -p COM12 -e 100               # erase 100K codeflash
    kings_wch_isp -p COM12 -c fw.hex            # burn fw.hex
    kings_wch_isp -p COM12 -e 128 -c fw.hex     # erase 128K flash before burn fw.hex to code flash


'''

print("*****************************************")
argv = None
if argv is None:
    argv = sys.argv[1:]
    #print(argv)
    try:
        opts, args = getopt.getopt(argv, 'hVc:d:e:Ew:Wp:v', ['help', 'version','codeflash=','dataflash=','erase=',\
            'eraseall','wipe=','wipeall','port=','baudrate=','baudratetry=','baudratecoe=','power_off_time=','verify','verify_ignore','power_on_wait_time=','uart_try_time=',\
                'iap_config=','isp_config=','chip_config=','debug','debug_level=','mtu=','isp_mode='])
        for o,a in opts:
            #print(o,a)
            if o in ('-h', '--help'):
                print(USAGE)
                sys.exit()
            if o in ('-V', '--version'):
                print(VERSION)
                sys.exit()
            if o in ('-c', '--codeflash'):
                code_erase_needed = True
                code_flash_file = a
                print("Code  : %s"%code_flash_file)
            if o in ('-d', '--dataflash'):
                data_erase_needed = True
                data_flash_file = a
                print("Data  : %s"%data_flash_file)
            if o in ('-e','--erase'):
                code_erase_needed = True
                code_erase_length = str_to_int("code_erase length",a)
                #print("still not support ! ");
            if o in ("-E",'--eraseall'):
                code_erase_needed = True
                code_erase_all = True
            if o in ('-w','--wipe'):
                data_erase_needed = True
                data_erase_length = str_to_int("data_erase length",a)
            if o in ("-W",'--wipeall'):
                data_erase_needed = True
                data_erase_all = True
            if o in ('-p', '--port'):
                serial_port = a
            if o in ("","--baudrate"):
                baudrate = str_to_int("baudrate",a)
            if o in ("",'--baudratetry'):
                #print(o)
                #print("band try")
                baudrate_try = str_to_int("baudrate_try",a)
            if o in ("",'--baudratecoe'):
                #print(o)
                baudrate_coe = str_to_float("baudratecoe",a)
                if(baudrate_coe > 5.0):
                    download_exit("%s value is not vailed,should not >5.0 !"%a)
                if(baudrate_coe < 0.1):
                    download_exit("%s value is not vailed,should not <0.1 !"%a)                    
                #print("baudratecoe",a)
                #baudrate_try = str_to_int("baudrate_try",a)
            if o in ("",'--power_off_time'):
                #print(o)
                #print("band try")
                power_off_time = str_to_int("power_off_time",a)
            if o in ("",'--power_on_wait_time'):
                #print(o)
                #print("band try")
                power_on_wait_time = str_to_int("power_on_wait_time",a)
            if o in ("",'--uart_try_time'):
                #print(o)
                #print("band try")
                uart_try_time = str_to_int("uart_try_time",a)
            if o in ('-v', '--verify'):
                verify_mode = True
            if o in ("", '--verify_ignore'):
                verify_ignore = True
            if o in ("",'--iap_config'):
                iap_config = str_to_int("iap_config",a)
            if o in ("",'--isp_config'):
                isp_config = str_to_int("isp_config",a)
            if o in ("",'--chip_config'):
                chip_config = str_to_int("chip_config",a)

            if o in("",'--debug'):
                if(debug_level == 0):
                    debug_level = 1
            if o in("",'--debug_level'):
                level = str_to_int("chip_config",a)
                if(level<1):
                    debug_level = 1
                elif(level >4):
                    debug_level = 4
                else:
                    debug_level = level

            if o in("",'--mtu'):
                mtu_user = str_to_int("mtu",a)
                if(mtu_user>256):
                    download_exit("mtu should >= 64 and <=256")
                if(mtu_user<64): 
                    download_exit("mtu should >= 64 and <=256")  
                if(debug_level>0):
                    print("user force mtu : %d"%(mtu_user))  
            if o in("",'--isp_mode'):
                isp_mode = str_to_int("isp_mode",a)
                if(isp_mode>1):
                    download_exit("isp_mode shoud be 0 or 1") 


    except getopt.GetoptError:
        e = sys.exc_info()[1]     # current exception
        sys.stderr.write(str(e)+"\n")
        sys.stderr.write(USAGE+"\n")
        sys.exit()
        
print("Port    : %s"%serial_port)
print("Baud    : %d"%baudrate)
print("Baudex  : %d"%baudrate_try)
if(baudrate_coe != 1.0):
    print("Baud_R  : %d"%int(baudrate*baudrate_coe))
    print("Baudex_R: %d"%int(baudrate_try*baudrate_coe))

print("Isp_mode: %s"%isp_mode_str[isp_mode])
print("*****************************************")

     
try:
    com = serial.Serial(serial_port,timeout=0.005,baudrate=int(baudrate*baudrate_coe),xonxoff=False,rtscts=False,dsrdtr=False)
except :
    download_exit("serial port open error!")

get_id       =[0xA1,0x12,0x00,0x73,0x13,0x4D,0x43,0x55,0x20,0x49,0x53,0x50,0x20,0x26,0x20,0x57,0x43,0x48,0x2E,0x43,0x4e]
get_config   =[0xA7,0x02,0x00,0x1F,0x00]
set_config   =[0xa8,0x0e,0x00,0x07,0x00,0xff,0xff,0xff,0xff,      0xff,0xff,0xff,0xff,        0x45,0x0f,0xff,0x4f];
send_key_cmd =[0xA3]
#code_flash_erase = [0xa4,0x04,0x00,0x00,0x01,0x00,0x00]

reset_target =[0xa2,0x01,0x00,0x00] 
def list_dump(list):
    for i in list:
        print("%02X"%i,end=" ")
        sys.stderr.flush()
    print()

def command_check(cmd):
    checksum = 0
    for i in cmd[2:-1]:
        checksum += i
    if(cmd[-1] == (checksum&0xff)):
        return True
    return False

def send_command(cmd_data):
    cmd = [0x57,0xab]
    cmd += cmd_data
    checksum = 0x00
    for i in cmd_data:
        #print("%02X"%i,end=" ")
        checksum += i
    cmd.append(checksum&0xff)
    return cmd
#def rx_anlyze(rx_data)
    
#send_command(send_data)
#send_command(send_data2)

test_send = [0x57,0xAB, 0xA1, 0x12 ,0x00 ,0x82 ,0x16 ,0x4D ,0x43 ,0x55 ,0x20,\
             0x49 ,0x53 ,0x50 ,0x20 ,0x26 ,0x20 ,0x57 ,0x43 ,0x48 ,0x2E ,0x43,\
             0x4E ,0x43]




FIND_UART_MSG_HEAD  = 0
FIND_CMD            = 1
FIND_CMD_STATUS     = 2
FIND_CMD_LENGTH     = 3
FIND_CMD_MSG        = 4
FIND_CMD_CHECKSUM   = 5

last_data = 0;
current_state = FIND_UART_MSG_HEAD
current_length_index = 0
current_msg_length = 0
current_msg = []
current_cmd = 0
def get_read(rx):
    global last_data;
    global current_state
    global current_msg
    global checksum
    global current_length_index
    global current_msg_length
    global current_cmd 
    done = False
    resp = []
    for byte in rx:
        #print("%02x"%byte)
        if(current_state == FIND_UART_MSG_HEAD):
            if(byte == 0x55):
                current_msg = []
                current_msg.append(byte)
            elif(byte == 0xaa):
                current_msg.append(byte)
                current_state = FIND_CMD
                current_length_byte = 0
                #print("go to state 1");
        elif(current_state == FIND_CMD):
            checksum = byte;
            current_cmd = byte
            current_state = FIND_CMD_STATUS
            current_length_index = 0
            current_msg.append(byte)
            #print("CMD:%02x"%current_cmd)
        elif(current_state == FIND_CMD_STATUS):
            #print("status=%02x"%byte)
            current_msg.append(byte)
            checksum+= byte
            current_state = FIND_CMD_LENGTH
        elif(current_state == FIND_CMD_LENGTH):
            checksum+= byte
            if(current_length_index):
                current_msg_length = (byte*8)+current_msg_length
                current_state = FIND_CMD_MSG
  
                current_length_index = 0
                #print("len:%d"%current_msg_length);
            else:
                current_msg_length = byte
                #print("msg length1:%d"%current_msg_length);
                current_length_index = 1
            current_msg.append(byte)
        elif(current_state == FIND_CMD_MSG):
            checksum+= byte
            current_msg.append(byte)
            current_length_index +=1
            if(current_length_index >= current_msg_length):
                current_state = FIND_CMD_CHECKSUM
        elif(current_state == FIND_CMD_CHECKSUM):
                resp = current_msg[2:]
                if(debug_level>3):
                    print("<-",bytes(current_msg).hex())
                if((checksum&0xff) == byte):
                    done = True
                else:
                    print("checksum error:%02x"%(checksum&0xff),byte);
                    #print(hex(checksum),hex(byte))
                current_state = FIND_UART_MSG_HEAD
                #print("CMD:%02X,LEN:%02d->%s"%(current_cmd,current_msg_length,bytes(current_msg).hex()))
                '''
                if(current_cmd == 0xa2):
                    print("----------------new rx ------------------")
                elif(current_cmd == 0xa3):
                    list_test = [0,0,0,0,0,0,0]
                    for i in range(len(current_msg)):
                        list_test[i%7] ^= current_msg[i]
                    print(bytes(list_test).hex())
                '''    

        last_data = byte
    #print(done)    
    return done,resp
        


def wch_isp_transfer_uart(req):

    global com
    checksum = 0
    cmd = [0x57,0xab]
    cmd += req
    for i in req:
        checksum += i
    cmd.append(checksum&0xff)
    if(debug_level>3):
        print("->",bytes(cmd).hex())
    com.write(bytearray(cmd))
    timestamp = time.time()
    #timeout = 0
    while True:
        #time.sleep(0.001)
        should_rx_length = com.inWaiting();
        if(should_rx_length):
            status,resp = get_read(com.read(should_rx_length))
            #print("RESP 2:",resp[2])
            if((True == status) and (resp[0] == req[0])):
                #print("success")
                return True,resp
        #timeout += 1
        #time.sleep(0.001)
        #time.sleep(0.0001)
        #time.sleep(0.00001)
        #if(timeout>100000):
        #    return False,[]
        if((time.time() - timestamp) > 1.0):
            return False,[]

def wch_isp_uart_wait(timeout):
    #print("wait time",timeout)
    global com
    req = [0xA1,0x12,0x00,0x73,0x13,0x4D,0x43,0x55,0x20,0x49,0x53,0x50,0x20,0x26,0x20,0x57,0x43,0x48,0x2E,0x43,0x4e];
    checksum = 0
    for i in req:
        checksum += i
    req.append(checksum&0xff)
    cmd = [0x57,0xab];
    cmd += req
    #com.timeout = 0.005
    should_rx_length = 9
    try_times_cnt = 0
    timestamp = time.time()
    #print(timestamp)
    #rsp = []
    while True:
        com.write(bytearray(cmd))
        rsp = com.read(should_rx_length)
        if(len(rsp)>= 9):
            #print(bytes(rsp).hex())
            print("bootloader enter success,try times=%d"%try_times_cnt)
            return True
        try_times_cnt += 1;
        if((time.time() - timestamp) > timeout):
            #print(time.time())
            return False;

#read code flash
if(code_flash_file != ""):
    if(".hex" == os.path.splitext(code_flash_file)[-1].lower()):
        #print("this is a hex file")
        try:
            ih = IntelHex(code_flash_file)
        except FileNotFoundError:
            print("firmware file not exist!");
            download_exit("download failed and exit!");
        except UnicodeDecodeError:
            print("firmware file error! should be <bin> or <hex> file.");
            download_exit("download failed and exit!");
        except:
            print("firmware file error!");
            download_exit("download failed and exit!");

        bin_start_addr = ih.segments()[0][0]
        bin_end_addr = ih.segments()[-1][-1]
        bin_length = bin_end_addr-bin_start_addr
        if(bin_start_addr != 0):
            print("Warning:")
            print("    Hex start addr : 0x%08x"%bin_start_addr)
            print("    Real length    : %d   bytes"%bin_length); 
            #print('    Filling with   : "0xff" ');
            
            #for i in range(0,bin_start_addr):
            #    ih[i] = 0xff;
            #bin_length = bin_end_addr
        print("firmware length:%d bytes"%bin_length)
        bin_length += 7
        bin_length &= 0xfffffff8
    else:
        bin_start_addr = 0
        print("firmware is not hex file,process as binary file")
        f = open(code_flash_file,"rb")
        bin_length = os.path.getsize(code_flash_file)
        #print(bin_length)
        ih = []
        for i in range(bin_length):
            ih.append(ord(f.read(1)))
        f.close();
        print("firmware length:%d bytes"%bin_length)
        while(bin_length&7 != 0):
            ih.append(0xff)
            bin_length+=1
        #print("after offset bin length=%d"%bin_length)
        #print(len(ih))  
        #print("doing as bin")
        #print(ih[0:8])
    if(bin_length > (1024*1024)):
        download_exit("firmware too large, please check it");

#read data flash
if(data_flash_file != ""):
    if(".hex" == os.path.splitext(data_flash_file)[-1].lower()):
        #print("this is a hex file")
        try:
            ih_data = IntelHex(data_flash_file)
        except FileNotFoundError:
            print("data flash file not exist!");
            download_exit("download failed and exit!");
        except UnicodeDecodeError:
            print("data flash file error! should be <bin> or <hex> file.");
            download_exit("download failed and exit!");
        except:
            print("data flash file error!");
            download_exit("download failed and exit!");

        data_bin_start_addr = ih_data.segments()[0][0]
        data_bin_end_addr = ih_data.segments()[-1][-1]
        data_bin_length = data_bin_end_addr - data_bin_start_addr
        if(data_bin_start_addr != 0):
            print("Warning:")
            print("    Hex start addr : 0x%08x"%data_bin_start_addr)
            print("    Real length    : %d   bytes"%data_bin_length); 
            print('    Filling with   : "0xff" ');
            for i in range(0,data_bin_start_addr):
                ih_data[i] = 0xff;
       
            data_bin_length = data_bin_end_addr
            

        print("data flash length:%d bytes"%data_bin_length)
        data_bin_length += 7
        data_bin_length &= 0xfffffff8
    else:
        print("firmware is not hex file,process as binary file")
        f = open(data_flash_file,"r+b")
        data_bin_length = os.path.getsize(data_flash_file)
        #print(bin_length)
        ih_data = []
        for i in range(data_bin_length):
            ih_data.append(ord(f.read(1)))
        f.close()
        print("data length:%d bytes"%data_bin_length)
        while(data_bin_length&7 != 0):
            ih_data.append(0xff)
            data_bin_length+=1
        #print("after offset bin length=%d"%bin_length)
        #print(len(ih))  
        #print("doing as bin")
        #print(ih[0:8])
    if(data_bin_length > (1024*1024)):
        download_exit("data too large, please check it");
    if(data_erase_length <((data_bin_length+1023)//1024)):
        data_erase_length = (data_bin_length+1023)//1024


#ih = IntelHex(code_flash_file)

start_timestamp = time.time()
print("downloading start at : [%s]"%(time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(start_timestamp))))
print("try to enter boottloader");
sys.stdout.flush()

'''
DTR RTS   RST   GPIO0
1    1    1     1
0    0    1     1
1    0    0     1
0    1    1     0
'''
  
com.setRTS(True)  #RTS L
com.setDTR(False) #DTR H  
#com.setDTR(com.dtr)
if(isp_mode == 1): #isp uart -> usb0)
    com.write(b"wchisp usb\r\n")
    mtu_user = 64
time.sleep(power_off_time/1000)

com.setRTS(False) #RTS H
com.setDTR(True)  #DTR L
#com.setDTR(com.dtr)
#time.sleep(150/1000)
time.sleep(power_on_wait_time/1000)
com.flushInput() #shuold clear rx fifo,avoid user data cause rx error 
if(False == wch_isp_uart_wait(uart_try_time/1000)):
    com.setRTS(False)
    com.setDTR(False) #DTR H
    download_exit("bootloader enter failed after try %dms !"%uart_try_time);

com.setRTS(False)
com.setDTR(False)     #DTR H
#download_exit("bootloader enter failed after try %dms !"%uart_try_time);

state = 0

#mcu_id     = 0x00
#mcu_family = 0x00
boot_ver   = 00.00
unique_id  = []
xor_key    = []


chip_famliy = 0
chip_id     = 0
chip_string = ""

iap_config_info  = []
isp_config_info  = []
chip_config_info = []

# get chip id and family
status,resp = wch_isp_transfer_uart(get_id)
if(status):
    #print(bytes(resp).hex())
    chip_id = resp[4]
    chip_famliy = resp[5]
    print("chip_id       : [ %02x ]"%chip_id)
    print("chip_famliy   : [ %02x ]"%chip_famliy)
    
    index = 0
    for chips in wch_chip_config.chips_info:
        if (chips[0] == chip_famliy) and (chips[1] == chip_id):
            print("chips_name    : [ %s ]"%chips[2])
            code_write_last_empty_needed = chips[7]
            end_with_hardreboot          = chips[8]
            mtu                          = chips[9]
            break
        index +=1
    if(mtu_user):
        mtu = mtu_user    
    if(debug_level >3):
        print("code_write_last_empty_needed :%d"%code_write_last_empty_needed)
        print("end_with_hardreboot          :%d"%end_with_hardreboot)
        print("mtu                          :%d"%mtu)
else:
    download_exit("get_id error")
sys.stdout.flush()


def __gen_key_values(chip_id, chip_uid_chksum):
	# In original soft KeyBase length = 30 + (random int)%31 
	key_base_len = random.randint(30,61)
	key_base = bytearray(key_base_len)
	for i in range(key_base_len):
		key_base[i] = random.randint(0,255)
	key = bytearray(8)
	key[0] = chip_uid_chksum ^ key_base[ 4 * (key_base_len // 7)]
	key[1] = chip_uid_chksum ^ key_base[      key_base_len // 5 ]
	key[2] = chip_uid_chksum ^ key_base[      key_base_len // 7 ]
	key[3] = chip_uid_chksum ^ key_base[ 6 * (key_base_len // 7)]
	key[4] = chip_uid_chksum ^ key_base[ 3 * (key_base_len // 7)]
	key[5] = chip_uid_chksum ^ key_base[ 3 * (key_base_len // 5)]
	key[6] = chip_uid_chksum ^ key_base[ 5 * (key_base_len // 7)]
	key[7] = (chip_id + key[0]) & 0xff
	return key, key_base

#### get config    
status,resp = wch_isp_transfer_uart(get_config)
if(status):
    #print(bytes(resp).hex())
    boot_ver  = resp[18]*10+resp[19]*1+resp[20]/10+resp[21]/100
    unique_id = resp[22:30]
    iap_config_info  = resp[6:10]
    isp_config_info  = resp[10:14]
    chip_config_info = resp[14:18]
    print("bootloader ver: [ %02.2f ]"%(boot_ver))
    print("unique_id     : [ %02X-%02X-%02X-%02X-%02X-%02X | %02X-%02X ]"%(unique_id[0],unique_id[1],unique_id[2],unique_id[3],unique_id[4],unique_id[5],unique_id[6],unique_id[7]))
    print("iap_config    : [ 0x%08x ]"%(int.from_bytes(iap_config_info,'little')));
    print("isp_config    : [ 0x%08x ]"%(int.from_bytes(isp_config_info,'little')));
    print("chip_config   : [ 0x%08x ]"%(int.from_bytes(chip_config_info,'little')));
    sys.stdout.flush()

    checksum = 0
    for byte in unique_id:
        checksum += byte
    checksum &= 0xff
    if(debug_level>0):
        print("uid_ckecksum  : 0x%02x"%(checksum))
    
    xor_key,key_base = __gen_key_values(chip_id,checksum)
    send_key_cmd.append(len(key_base)&0xff)
    send_key_cmd.append((len(key_base)//256)&0xff)
    send_key_cmd += key_base
    if(debug_level>0):
        print("key_base_len  : %d"%(len(key_base)))
    '''
    for i in range(8):
        xor_key.append(checksum)
    xor_key[7] = (chip_id+xor_key[1])&0xff
    '''
    if(debug_level>0):
        print("xor_key       : %s"%(bytes(xor_key).hex()))
else:
    download_exit("get_config error")
sys.stdout.flush()


#### exchange baudrate
if(baudrate != baudrate_try):
    bandrate = baudrate_try
    #print("baudrate exchange:%dbps"%(bandrate))
    exchange_baudrate_cmd = [0xc5,0x04,0x00]
    exchange_baudrate_cmd.append((baudrate_try>>0)&0xff)
    exchange_baudrate_cmd.append((baudrate_try>>8)&0xff)
    exchange_baudrate_cmd.append((baudrate_try>>16)&0xff)
    exchange_baudrate_cmd.append((baudrate_try>>24)&0xff)
    status,resp = wch_isp_transfer_uart(exchange_baudrate_cmd)
    if(status):
        #print(bytes(resp).hex())
        if(resp[4] ==  0x00):
            com.baudrate = int(baudrate_try*baudrate_coe)
            print("baudrate exchange success: %d bps."%(baudrate_try))
        else:
            print("baudrate exchange:%d bps,error:%d,use 115200"%(baudrate_try,resp[4]))
sys.stdout.flush()


#write chip config and user config
if(iap_config or isp_config or chip_config ):
    #print(chip_config)
    #print("%02X,%02X,%02X,%02X"%((chip_config>>24)&0xff,(chip_config>>16)&0xff,(chip_config>>8)&0xff,(chip_config>>0)&0xff))
    if(iap_config):
        #print("ISP config valied %08x"%isp_config);
        set_config[5] = (iap_config>>0)&0xff;
        set_config[6] = (iap_config>>8)&0xff;
        set_config[7] = (iap_config>>16)&0xff;
        set_config[8] = (iap_config>>24)&0xff;
    else:
        set_config[5] = iap_config_info[0]
        set_config[6] = iap_config_info[1]
        set_config[7] = iap_config_info[2]
        set_config[8] = iap_config_info[3]
    if(isp_config):
        #print("ISP config valied %08x"%isp_config);
        set_config[9] = (isp_config>>0)&0xff;
        set_config[10] = (isp_config>>8)&0xff;
        set_config[11] = (isp_config>>16)&0xff;
        set_config[12] = (isp_config>>24)&0xff;
    else:
        set_config[9] = isp_config_info[0]
        set_config[10] = isp_config_info[1]
        set_config[11] = isp_config_info[2]
        set_config[12] = isp_config_info[3]
        
    if(chip_config):
        set_config[13] = (chip_config>>0)&0xff;
        set_config[14] = (chip_config>>8)&0xff;
        set_config[15] = (chip_config>>16)&0xff;
        set_config[16] = (chip_config>>24)&0xff;
    else:
        set_config[13] = chip_config_info[0]
        set_config[14] = chip_config_info[1]
        set_config[15] = chip_config_info[2]
        set_config[16] = chip_config_info[3]

    print("set config start:\n\
        chip_config: [ 0X%08X ]\n\
        isp_config : [ 0X%08X ]\n\
        chip_config: [ 0X%08X ]"\
        %(int.from_bytes(set_config[5:9],'little'),\
           int.from_bytes(set_config[9:13],'little'),\
          int.from_bytes(set_config[13:17],'little')))
    #list_dump(set_config)
    #print(len(set_config))
    status,resp = wch_isp_transfer_uart(set_config)
    if(status):
        #print(bytes(resp).hex())
        if(resp[4] ==  0x00):
            print("set config success")
        else:
            print("set config failed")
    else:
        download_exit("set_config error")
    sys.stdout.flush()

#send key 
status,resp = wch_isp_transfer_uart(send_key_cmd)
if(status):
    #print(bytes(resp).hex())
    checksum = 0
    for byte in xor_key:
        checksum += byte
    checksum &= 0xff
    if(resp[4] !=  checksum):
        print("key not allowed")
sys.stdout.flush()




if(verify_mode == True):
    code_erase_needed = False
# erase code flash
if(code_erase_needed):
    #code_erase_length += bin_start_addr&0xffffff;
    if(code_erase_length <((bin_length+(bin_start_addr&0xffffff)+1023)//1024)):
        code_erase_length = (bin_length+(bin_start_addr&0xffffff)+1023)//1024
    if(code_erase_length <8):
        code_erase_length = 8
    for chips in wch_chip_config.chips_info:
        #print("check   chip family:%02x,chip_id:%02x"%(chips[0],chips[1]))
        #print("current cchip_hip family:%02x,chip_id:%02x"%(chip_famliy,chip_id))
        if (chips[0] == chip_famliy) and (chips[1] == chip_id):
            #print("chip info match")
            if(code_erase_all):
                code_erase_length = chips[3]
            else:
                if(code_erase_length > chips[3]):
                    code_erase_length = chips[3]
                    
      
    print("code flash erase start,length:%d KB"%code_erase_length)

    sys.stdout.flush()

    code_flash_erase = [0xA4,0x04,0x00]
    code_erase_length = code_erase_length
    code_flash_erase.append((code_erase_length>>0)&0xff)
    code_flash_erase.append((code_erase_length>>8)&0xff)
    code_flash_erase.append((code_erase_length>>16)&0xff)
    code_flash_erase.append((code_erase_length>>24)&0xff)
    status,resp = wch_isp_transfer_uart(code_flash_erase)
    if(status):
        print("code flash erase success")
    else:
        download_exit("code flash erase failed");
        
    sys.stdout.flush()

if(code_flash_file != ""):
    if(verify_mode == False):
        ####### write code flash
        print("code flash write start,length:%d bytes"%bin_length)
        sys.stdout.flush()
        #addr_offset = 0
        addr_offset = bin_start_addr
        bin_have = bin_length
        #print(bin_have)
        #sys.stdout.flush()
        #bar = ChargingBar('writing code flash:', max=bin_length//56,suffix='%(percent)d%% [%(elapsed_td)s / %(eta)d / %(eta_td)s]')

        while bin_have:
            write_len = (mtu-8)
            if(bin_have<(mtu-8) ):
                write_len = bin_have
            
            cmd_write_code_flash = [0xa5]

            cmd_write_code_flash.append((write_len+5)&0xff)
            cmd_write_code_flash.append(((write_len+5)>>8)&0xff)

            cmd_write_code_flash.append(addr_offset&0xff)
            cmd_write_code_flash.append((addr_offset>>8)&0xff)
            cmd_write_code_flash.append((addr_offset>>16)&0xff)
            cmd_write_code_flash.append((addr_offset>>24)&0xff)

            cmd_write_code_flash.append(0x00)
            #print(bytes(cmd_write_code_flash).hex())
            for i in range(write_len):
                cmd_write_code_flash.append(ih[addr_offset+i]^xor_key[(addr_offset+i)%8])
                
            #print(bytes(cmd_write_code_flash).hex())
            status,resp = wch_isp_transfer_uart(cmd_write_code_flash)
            if(status):
                if(len(resp) < 6):
                    download_exit("write code flash failed:resp length < 3");
                if(resp[2] != 2):
                    download_exit("write code flash failed:resp data length != 2");
                if((resp[4]+(resp[5]<<8))  != 0):
                    download_exit("write code flash failed,offset:%08x:resp error %04x,"%(addr_offset,resp[4]+(resp[5]<<8)));  
                #print(bytes(resp).hex())
                #print("code write done")
                addr_offset += write_len;
                bin_have -= write_len;
                #bar.next()
                #sys.stdout.flush()
                #print("%02d%%"%(addr_offset*100//bin_length),end=" ")
            else:
                #bar.finish()
                print("code flash write failed,offset address:%08x"%addr_offset)
                download_exit(bytes(resp).hex())
        if(code_write_last_empty_needed):         
            cmd_write_code_flash = [0xa5]

            cmd_write_code_flash.append((0+5)&0xff)
            cmd_write_code_flash.append(((0+5)>>8)&0xff)

            cmd_write_code_flash.append(addr_offset&0xff)
            cmd_write_code_flash.append((addr_offset>>8)&0xff)
            cmd_write_code_flash.append((addr_offset>>16)&0xff)
            cmd_write_code_flash.append((addr_offset>>24)&0xff)

            cmd_write_code_flash.append(0x00)
        
            #print(bytes(cmd_write_code_flash).hex())
            status,resp = wch_isp_transfer_uart(cmd_write_code_flash)
            if(status):
                if(len(resp) < 6):
                    download_exit("write code flash failed:resp length < 3");
                if(resp[2] != 2):
                    download_exit("write code flash failed:resp data length != 2");
                if((resp[4]+(resp[5]<<8))  != 0):
                    download_exit("write code flash failed,offset:%08x:resp error %04x,"%(addr_offset,resp[4]+(resp[5]<<8)));  
            else:
                #bar.finish()
                print("code flash write failed,offset address:%08x"%addr_offset)
                download_exit(bytes(resp).hex())
        print("code flash write success")
        sys.stdout.flush()


    if(verify_ignore == True):
        print("code flash verify ignored,verify_ignore valid");
    else:
        ####### verify code flash
        print("code flash verify start,length:%d bytes"%bin_length)
        sys.stdout.flush()
        #bar = ChargingBar('verifying code flash:', max=bin_length//56,suffix='%(percent)d%% [%(elapsed_td)s / %(eta)d / %(eta_td)s]')
        #addr_offset = 0
        addr_offset = bin_start_addr
        bin_have = bin_length
        #print(bin_have)
        while bin_have:
            write_len = (mtu-8);
            if(bin_have<(mtu-8)):
                write_len = bin_have
            
            cmd_write_code_flash = [0xa6]

            cmd_write_code_flash.append((write_len+5)&0xff)
            cmd_write_code_flash.append(((write_len+5)>>8)&0xff)

            cmd_write_code_flash.append(addr_offset&0xff)
            cmd_write_code_flash.append((addr_offset>>8)&0xff)
            cmd_write_code_flash.append((addr_offset>>16)&0xff)
            cmd_write_code_flash.append((addr_offset>>24)&0xff)

            cmd_write_code_flash.append(0x00)
            #print(bytes(cmd_write_code_flash).hex())
            for i in range(write_len):
                cmd_write_code_flash.append(ih[addr_offset+i]^xor_key[(addr_offset+i)%8])
                
            #print(bytes(cmd_write_code_flash).hex())
            status,resp = wch_isp_transfer_uart(cmd_write_code_flash)
            if(status):
                if(len(resp) < 6):
                    download_exit("verifying code flash failed:resp length < 3");
                if(resp[2] != 2):
                    download_exit("verifying code flash failed:resp data length != 2");
                if((resp[4]+(resp[5]<<8))  != 0):
                    download_exit("verifying code flash failed,offset:%08x:resp error %04x,"%(addr_offset,resp[4]+(resp[5]<<8)));    
                #print(bytes(resp).hex())
                #print("code write done")
                addr_offset += write_len;
                bin_have -= write_len;
                #bar.next()
                #print("%02d%%"%(addr_offset*100//bin_length),end=" ")
            else:
                #bar.finish()
                print("code flash verify failed,offset address:%08x"%addr_offset)
                download_exit(bytes(resp).hex())
        #bar.finish()
        print("code flash verify success")
        sys.stdout.flush()

#data flash erase
#a9 05 00 00 00 00 00 02 

if (verify_mode):
    print("verify mode,skip erase!\r\n");
    data_erase_needed = False
if(data_erase_needed ):
    for chips in wch_chip_config.chips_info:
        #print("check   chip family:%02x,chip_id:%02x"%(chips[0],chips[1]))
        #print("current chip family:%02x,chip_id:%02x"%(chip_famliy,chip_id))
        if (chips[0] == chip_famliy) and (chips[1] == chip_id):
            #print("chip info match")
            if(data_erase_all):
                data_erase_length = chips[4]
            else:
                if(data_erase_length > chips[4]):
                    data_erase_length = chips[4]

    print("data flash erase start,length:%d KB"%data_erase_length)
    sys.stdout.flush()

    #data_flash_erase = [0xA9,0x05,0x00,0x00,0x00,0x00,0x00,28]

    #data_flash_erase = [0xA9,0x05,0x00,0x00,0x00,0x00,0x00] #1byte
    
    data_flash_erase =  [0xA9,0x08,0x00,0x00,0x00,0x00,0x00]  #4byte

    data_erase_length = data_erase_length
    
    data_flash_erase.append((data_erase_length>>0)&0xff)
    data_flash_erase.append((data_erase_length>>8)&0xff)
    data_flash_erase.append((data_erase_length>>16)&0xff)
    data_flash_erase.append((data_erase_length>>24)&0xff)
    #print(data_flash_erase)
    #print ('[{}]'.format(', '.join(hex(x) for x in data_flash_erase)))
    #data_flash_erase.append((data_erase_length)&0xff)
    status,resp = wch_isp_transfer_uart(data_flash_erase)
    if(status):
        print("data flash erase success")
        #print(resp)
        #print ('[{}]'.format(', '.join(hex(x) for x in resp)))
    else:
        download_exit("data flash erase failed");
        
    sys.stdout.flush()


if(data_flash_file != ""):
    if(verify_mode == False):
    #if(0):
        ####### write code flash
        print("data flash write start,length:%d bytes"%data_bin_length)
        sys.stdout.flush()
        addr_offset = 0
        bin_have = data_bin_length
        #print(bin_have)
        #sys.stdout.flush()
        #bar = ChargingBar('writing code flash:', max=bin_length//56,suffix='%(percent)d%% [%(elapsed_td)s / %(eta)d / %(eta_td)s]')

        while 1:
            write_len = (mtu-8);
            if(bin_have<(mtu-8)):
                write_len = bin_have
            
            cmd_write_data_flash = [0xaa]

            cmd_write_data_flash.append((write_len+5)&0xff)
            cmd_write_data_flash.append(((write_len+5)>>8)&0xff)

            cmd_write_data_flash.append(addr_offset&0xff)
            cmd_write_data_flash.append((addr_offset>>8)&0xff)
            cmd_write_data_flash.append((addr_offset>>16)&0xff)
            cmd_write_data_flash.append((addr_offset>>24)&0xff)

            cmd_write_data_flash.append(0x00)
            #print(bytes(cmd_write_code_flash).hex())
            for i in range(write_len):
                cmd_write_data_flash.append(ih_data[addr_offset+i]^xor_key[(addr_offset+i)%8])
                
            if(debug_level >=3):
                print("data write:%8x,len:%d"%(addr_offset,write_len));
                print("data write raw:",end="")
                print(bytes(ih_data[addr_offset:addr_offset+write_len]).hex())
            #print(bytes(cmd_write_code_flash).hex())
            status,resp = wch_isp_transfer_uart(cmd_write_data_flash)
            if(status):

                #print(bytes(resp).hex())
                #print("code write done")
                addr_offset += write_len;
                #bin_have -= write_len;
                #bar.next()
                #sys.stdout.flush()
                #print("%02d%%"%(addr_offset*100//bin_length),end=" ")
            else:
                #bar.finish()
                print("data flash write failed,offset address:%08x"%addr_offset)
                download_exit(bytes(resp).hex())
            if(bin_have >0):
                bin_have -= write_len
            else:
                break
        print("data flash write success")
        sys.stdout.flush()


    ####### verify DATA use read dataflash
    print("data flash verify start,length:%d bytes"%data_bin_length)
    sys.stdout.flush()
    addr_offset = 0
    bin_have = data_bin_length;
    #print(bin_have)
    while bin_have:
        write_len = (mtu-8);
        if(bin_have<(mtu-8)):
            write_len = bin_have
         
        #[ab 06 00 5c 01 00 00 3a 00 ]
        cmd_read_data_flash = [0xab,0x06,0x00]


        if(debug_level>=3):
            print("verify data read,addr:%8x,len:%d"%(addr_offset,write_len))

        cmd_read_data_flash.append(addr_offset&0xff)
        cmd_read_data_flash.append((addr_offset>>8)&0xff)
        cmd_read_data_flash.append((addr_offset>>16)&0xff)
        cmd_read_data_flash.append((addr_offset>>24)&0xff)
        cmd_read_data_flash.append(write_len&0xff)
        cmd_read_data_flash.append((write_len>>8)&0xff)

        #print(bytes(cmd_write_code_flash).hex())
            
        #print(bytes(cmd_write_code_flash).hex())

        status,resp = wch_isp_transfer_uart(cmd_read_data_flash)
        #resp ab 00 0a 00 [ 00 00 ] [00 08 00 20 00 00 00 00]
        if(status):
            if((resp[2]-2) != write_len ):
                if(debug_level>=3):
                    print("ack length not match")
                download_exit("code flash verify failed,offset address:%08x"%addr_offset)
            #print("code write done")
 
            #print(bytes(ih_data[addr_offset:(addr_offset+16)]).hex());
            for i in range(resp[2]-2):
                if(ih_data[addr_offset+i] != resp[2+4+i]):
                    print(bytes(cmd_read_data_flash).hex())
                    print(bytes(resp).hex())

                    print("verify data failed,data not match")
                    if(debug_level>=3):
                        print("resp len:%d"%resp[2])
                        print("should be:");
                        print(bytes(ih_data[addr_offset:(addr_offset+resp[2]-2)]).hex());

                    download_exit("code flash verify failed,offset address:%08x"%addr_offset)
                    #print(bytes(ih_data[addr_offset:addr_offset+16]).hex());
                    sys.stdout.flush()
                    break;
            addr_offset += write_len;
            bin_have -= write_len;
            #bar.next()
            #print("%02d%%"%(addr_offset*100//bin_length),end=" ")
        else:
            if(debug_level>=3):
                print("ack status error")
            print("code flash verify failed,offset address:%08x"%addr_offset)
            download_exit(bytes(resp).hex())
    #bar.finish()
    print("code flash verify success")
    sys.stdout.flush()

# chip reset

print("chip reset start")
status,resp = wch_isp_transfer_uart(reset_target)
if(status):
    print("chip reset success")
else:
    print("chip reset failed")
'''
com.setDTR(False) 
if(end_with_hardreboot):
    com.setRTS(True)
    time.sleep(power_off_time/1000)
    com.setRTS(False)
'''
end_timestamp = time.time()
print("downloading end at : [%s],use: %f s"%(time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(end_timestamp)),(end_timestamp - start_timestamp)))
#print("downloading use    : %f s"%(end_timestamp - start_timestamp))
download_exit("downloading has been done and exit")    
