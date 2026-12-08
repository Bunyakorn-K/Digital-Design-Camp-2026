# Digital Design Camp 2026 (DDCamp2026)

Repository สำหรับเก็บซอร์สโค้ด โปรเจกต์ และเอกสารประกอบการอบรม **Digital Design Camp 2026** (FPGA / VHDL / Verilog)

## Tools & Environment
- **IDE / Synthesis:** Xilinx Vivado
- **HDL:** VHDL / Verilog
- **Target:** FPGA Board

## Directory Structure

```text
DDCamp2026/
├── Src/
│   ├── Code/
│   │   ├── Day1_Template_Coding/       # โครงสร้างโค้ดพื้นฐาน VHDL
│   │   ├── Day1_HSync_VSync/           # การสร้างสัญญาณ VGA (HSync / VSync)
│   │   ├── Day2_Exercise/              # แบบฝึกหัดและ Simulation
│   │   ├── Day3_TxSerialABC_combine/   # UART Transmitter (Tx)
│   │   ├── Day4_RxSerialLED_combine/   # UART Receiver (Rx) ควบคุม LED
│   │   ├── Day5_UARTFIFO/              # UART ร่วมกับ FIFO / IP Core
│   │   ├── Day5_TestFile/              # ไฟล์ทดสอบเพิ่มเติมสำหรับ Day 5
│   │   └── Contest_1/                  # โจทย์แข่งขัน (Contest)
│   └── Slide/                          # เอกสารประกอบการอบรม (PDF)
├── .gitignore
└── README.md
```

## How to Open Projects
1. เปิดโปรแกรม **Xilinx Vivado**
2. เลือก **Open Project** แล้วเลือกไฟล์ `.xpr` ภายในโฟลเดอร์ของแต่ละวันใน `Src/Code/`
3. หรือรันสคริปต์ `.tcl` (ถ้ามี) ผ่าน Vivado Tcl Console
