## BLE APP通信协议
  * 版本1.1.0,20251116
  * 双向鉴权芯片端暂未实现, 看有没有比较加

## 1. 广播协议
```c

// 自定义数据字段 类型0xff
// 位于广播包中
// 内容:
#define MFG_CODE  0xFF008001
#define PID       0x80a01118
typedef struct {
    uint32_t mfg_id;   //区分客户
    uint32_t pid   ;   //区分产品
    uint8_t mac[6];    //芯片mac地址,应对IOS拿不到芯片mac的情况
} __attribute__((packed, aligned(1))) adv_mfg_t;


// 广播名称 类型 0x09
// 位于扫描响应包中
uint8_t ble_adv_name[] = "K11-18";


/*
    推荐主机筛选行为:
    推荐按 0xff 字段中的 mfg_id 去筛选, 过滤出同一厂家的产品
    如果一个app还支持多个不同功能的产品, 则进一步再按pid去分类
    这样无论客户想改成什么名称都可以
*/
```

## 2. 通信协议

### BLE uuid
```
4a400001-b5a3-f393-abcd-e50e24dcca99    /* service */ 
4a400002-b5a3-f393-abcd-e50e24dcca99    /* write_no_rsp */ 
4a400003-b5a3-f393-abcd-e50e24dcca99    /* notify */

```

### 通信格式

```sh
# 为兼容串口方式, 本协议带了包头包尾
# 发送和接受的格式基本相同
区别是 两字节的头不同,以及CMD后的一个字节数据作用不同,对于发送保留固定0, 对于回复用于回复错误标志

# 主机发给目标芯片
[0x50] [0xA0] [CMD] [0]   [LEN_L] [LEN_H] LEN*[DATA] [CRC16_FROCRM_CMD_L] [CRC16_FROCRM_CMD_H]
# 目标芯片回复给主机
[0x51] [0xA1] [CMD] [ERR] [LEN_L] [LEN_H] LEN*[DATA] [CRC16_FROCRM_CMD_L] [CRC16_FROCRM_CMD_H]
 
# C结构体可定义
typedef struct {
   uint8_t cmd;
   uint8_t err;  // 正常回复为 0, 其他值意味着命令异常
   uint16_t len;
   union {
       uint8_t pdu[0];
       int16_t temp;     // in 0.1摄氏度
       struct {
            uint8_t index;
            uint32_t second;
       }__attribute__((packed, aligned(1))) timer;
       struct {
            uint8_t mode;  // 0,1
            uint8_t level; // 0,1
       }__attribute__((packed, aligned(1))) work;
   }__attribute__((packed, aligned(1)));
} __attribute__((packed, aligned(1))) user_msg_t;

```

### 功能
|命令 |简写          | 说明          | 数据长度           | 范围        |  示例数据 |
|----|-------------|----------------|--------------------|-------------|----------|
|0X01|TEMP_LEVEL_SET| 设置温度       |  2B 单位0.1摄氏度 |600-1200     | [20 03] = 0x320 = 800 = 80摄氏度|
|0X02|TEMP_LEVEL_GET| 获取设定的温度 |0                   | 0            |                     |
|0X03|TIME_GAP_SET  | 设置定时       |  5B[1B档位,4B时间(单位秒)]   |0-3,3600-86400  | [00] [10 0e 00 00 ] = 0xe10 = 3600 = 1h|
|0X04|TIME_GAP_GET  | 获取定时       |  1B档位             | 0-3  |                             |
|0X05|WORK_SET      | 工作模式设置   |  2B字节[1B开关,1B定时档位]    |0-1,0-2      | [00 01] |
|0X06|WORK_GET      | 获取工作模式   |  0                 |               |                        |
|0X80|APP_AUTH      | APP鉴权(*)    |  8字节,随机数        |            |                        | 
|0X81|MCU_AUTH      | MCU鉴权(*)    |  8字节              |            |                        | 
  * 探讨功能,暂未实现

```sh
# APP 鉴权
# app发随机数1: 0x44332211
# 芯片返回: 认证数据1 0xA4A3A2A1, 随机数2: 0x88776655
< [50 A0] [80] [00] [04 00] [11 22 33 44] [XX XX]
> [50 A0] [80] [00] [08 00] [A1 A2 A3 A4] [55 66 77 88] [XX XX]

# 芯片鉴权
# app发认证数据2: 0XA8A7A6A5
< [50 A0] [81] [00] [04 00] [A5 A6 A7 A8] [XX XX]
> [50 A0] [81] [00] [00 00] [XX XX]

# 设置温度 为80摄氏度, 20 03 = 0x320 = 800*0.1 = 80
# 发送2B: 2B温度
# 返回0B
< [50 A0] [01] [00] [02 00] [20 03] [4D 9E ] 
> [51 A1] [01] [00] [00 00] [B4 76]

# 获取温度 返回为80摄氏度, 20 03 = 0x320 = 800*0.1 = 80
# 发送0B
# 返回2B: 2B 温度
< [50 A0] [02] [00] [00 00] [68 ED]
> [51 A1] [02] [00] [02 00] [20 03] [AD 50] 



# 设置不同档位的定时
# 发送5B: 1B定时档位,4B定时时间
# 返回0B
< [50 A0] [03] [00] [05 00] [00] [10 0E 00 00 ] [XX XX] 
> [51 A1] [03] [00] [00 00] [DC 9B]



# 获取定时
# 发送1B: 定时档位
# 返回5B: 1B定时档位,4B定时时间
< [50 A0] [04] [00] [01 00] [00] [XX XX]
> [51 A1] [04] [00] [05 00] [00] [10 0E 00 00] [XX XX] 
# 绿档
< 50 A0 4 0 1 0 0 36 BE
> 51 A1 4 0 5 0 0 80 70 0 0 78 E0

# 黄档
< 50 A0 4 0 1 0 1 17 AE
> 51 A1 4 0 5 0 1 0 E1 0 0 18 D8

# 白档
< 50 A0 4 0 1 0 2 74 9E
> 51 A1 4 0 5 0 2 80 51 1 0 3C 26

# 设置工作模式
# 发送2B: 1B开关,1B定时档位
# 返回0B
< [50 A0] [05] [00] [02 00] [01 00] [XX XX] 
> [51 A1] [05] [00] [00 00] [45 BC]
# 或者
# 发送1B: 1B开关
# 返回0B
< [50 A0] [05] [00] [01 00] [00] [XX XX ] 
> [51 A1] [05] [00] [00 00] [45 BC]

# 获取工作模式
# 发送0B
# 返回2B: 1B开关,1B定时档位
< [50 A0] [06] [00] [00 00] [99 27]
> [51 A1] [06] [00] [02 00] [00 01] [A8 70 ] 

```



## 3. 附件

### 关于crc16
  * 按CRC-16/XMODEM 方式,如 [0x01 0x02 0x03 0x04]的结果是0x0D03, L:03 H:0D
```c
uint16_t crc16_xmodem(uint8_t *data, uint16_t length)
{
    uint8_t i;
    uint16_t crc = 0;            // Initial value
    while(length--)
    {
        crc ^= (uint16_t)(*data++) << 8; // crc ^= (uint16_t)(*data)<<8; data++;
        for (i = 0; i < 8; ++i)
        {
            if ( crc & 0x8000 )
                crc = (crc << 1) ^ 0x1021;
            else
                crc <<= 1;
        }
    }
    return crc;
}
```
### 关于鉴权
  * 用于APP 和mcu双向认证
  * 认证流程
    1. APP 用`80`命令发4字节`随机数R0`
    2. 芯片返回8字节数据, 包括根据`随机数R0`计算出的前4字节的`认证数据A0`, 和芯片端产生的4字节`随机数R1`
    3. APP 用`81`命令发根据`随机数R1`得到的4字节`认证数据A1`
    4. 芯片返回芯片认证状态
  * 关于认证计算方式推荐
```
step1: 拿到数组 [随机数R]
step2: 将[随机数R] 异或 [41 49 4F 54],得到[数组X]
step3: 将[数组X] 使用特殊CRC32 计算得到数组 [认证数据A],
step4: 返回[认证数据A]
```


### mac烧录方式：
python3 kings_wch_isp.py -p /dev/cu.usbmodem50547BE80D932 --baudratetry 2000000 -c /Users/l3/Git/k1118/requirementUpdate/测试固件_20251116/all_for_mp_k11_18_1119_disbale_dcdc.hex