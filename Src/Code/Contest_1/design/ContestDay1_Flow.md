# Contest 1 Flow



1. UserWrDdr

   * รับค่าจาก VGA TestPatt เขียนลง DDR โดยใช้การระบุตำแหน่ง DDR Address ไปให้	Asynchronous FIFO (เข้า MtDdrWr Clock คนละสัญญาณกัน) โดย

     * ส่งภาพ 1-4 ไป DDR image#1 จะเก็บที่ตำแหน่ง 0-128MB จากนั้นไล่ลำดับเรียงไปเรื่อยๆ
   * การทำงาน

     * MemInitDone เป็น 1 เมื่อ DDR Controller พร้อมทำงาน หลังจากจบ reset Process
     * Write Command (ส่ง Address) ได้แก่ (U2DCmdFfWrCnt, U2DCmdFfWrEn, U2DCmdFfWrData)

       * U2DCmdFfWrCnt (ดูจำนวน FIFO)
       * U2DCmdFfWrEn (ส่งสัญญาณว่าจะเขียน)
       * U2DCmdFfWrData (ส่ง Addr 22 bits)
     * Write Data (U2DDataFfWrCnt, U2DDataFfWrEn, U2DDataFfWrData)

       * U2DDataFfWrCnt (ดูจำนวน FIFO)
       * U2DDataFfWrEn (ส่งสัญญาณว่าจะเขียน)
       * U2DDataFfWrData (ส่งจาก  TestPatt อาจจะรับจาก T2UWrData)
     * TestPattern (T2UWrEn, T2UWrData, T2UWrCnt)

       * T2UWrEn (รับจากฝั่ง TestPattern)
       * T2UWrData (รับรูปมา 32 bits)
       * T2UWrCnt (จำนวนข้อมูลใน FIFO)
2. UserRdDdr

   * ออกแบบอ่านข้อมูลจาก DDR แสดงผลที่ HDMI
   * การทำงาน

     * Dip Switch ระบุภาพที่ต้องการแสดงบนจอ
     * HDMIEnable พร้อมทำงานให้สร้างสัญญาณเป็น 1 จะทำให้วงจรแสดงภาพเริ่มทำงาน
     * MemInitDone เป็น 1 เมื่อ DDR Controller พร้อมทำงาน หลังจากจบ reset Process
     * Read Command (D2UCmdFfWrCnt : in, D2UCmdFfWrEn : out, D2UCmdFfWrData : out)

       * D2UCmdFfWrCnt (ดูจำนวณ FIFO)
       * D2UCmdFfWrEn (ส่งสัญญาณไป FIFO ขออ่าน 1 clk cycle)
       * D2UCmdFfWrData (ส่ง Addr ไป)
     * Read Interface (D2UDataFfEmpty, D2UDataFfRdEn, D2UDataFfRdData)

       * D2UDataFfEmpty (FF ว่างไหม)
       * D2UDataFfRdEn (ไปขออ่านข้อมูลจาก D2UDataFf ที่รับมาจาก FIFO ของ MtDdrRd)
       * D2UDataFfRdData (รับจาก FIFO ของ MtDdrRd)
     * FIFO to HDMI (URd2HFfWrEn, URd2HFfWrData, URd2HFfWrCnt)

       * URd2HFfWrEn (ส่งไปบอก Ff ของ HDMI จะเขียน)
       * URd2HFfWrData (ส่งข้อมูล 128 bytes)
       * URd2HFfWrCnt (ดูขนาด FIFO)
3. MtDdrWr (ไม่ต้องแก้แต่ต้องทำความเข้าใจเงื่อนไข)

   * จะ fix Burst size ไปให้ AXI ที่ 128 bytes เสมอ)
   * มีการใช้ State Machine (stIdle, stGenReq, stWrTrans)

     * stIdle เริ่มเมื่อมีคำสั่งใน CmdFIFO อย่่างน้อย 1 ตัว (อ่านจาก U2DCmdFfEmpty = '0') และมีข้อมูลเก็บใน DataFIFO ครบ 1 คำสั่ง 128 bytes (เช็คจาก U2DDataFfRdCnt(15 downto 4) /= 0 → มีข้อมูลใน Data FIFO พร้อมให้อ่านอย่างน้อย 16 × 64-bit (= 128 bytes)
     * StGenReq ส่งคำสั่งเขียนไป
     * stWrTrans ส่ง 128 Bytes ไป
4. MtDdrRd (ไม่ต้องแก้แต่ต้องทำความเข้าใจเงื่อนไข)

   * จะ Fix Burst size ที่ 128 byte
   * มีการใช้ Sate (Idle, ChkFfReady, RdCmdFf, GenReq)

     * Idle เริ่มเมื่อ D2UCmdFfEmpty = '0' (เจอ Request ใหม่)
     * ChkFfRdy ดูว่า WDataFfWrCnt (DataFf) มีที่ว่างพอเก็บอีก 128 bytes ไหม)
     * RdCmdFf อ่านคำสั่งจาก CmdFIFO
     * GenReq ส่งคำสั่งอ่านจาก CmdFIFO ไป DDR Controller
5. Summary Flow

   * UserWrDdr เริ่มจาก TestPatt -> เข้า UserWrDdr -> FIFO (เก็บได้ 32 bits ใช่ไหมแต่่เหมือนส่งเรื่อยๆแล้วถ้าเต็มก็หยุดส่งรอโหลดเข้า DDR) -> MtDdrWr(จะส่งไปเก็บใน DDR)
   * &#x20;UserRdDdr เริ่มจาก DDR ส่งรูปที่เก็บไว้ -> MtDdrRd -> FIFO(เก็บได้ 16 32 แต่จะคอยส่งเริ่อยๆหาก cnt ยังไม่เต็ม) -> UserRdDdr -> FIFO (ฝั่ง HDMI) -> HDMI



# Contest 1 Design Step

1. คำนวณหาขอบเขต

   * ภาพมา 1 Burst = 128 Bytes = 32 words

     * บัสกว้าง 32 bit = 4 byte ต่อ 1 Cycle (ทุกๆ 32 Cycle ได้ 1 Address)
   * ขนาด 1 ภาพ 1024 x 768 pixels 1 pixel ใช้ข้อมูล 32 Bit = 1 Word

     * 1 ภาพ ใช้ 1024 \* 768 = 786,432 words (ขนาดประมาณ 786,432 \* 4 = 3,145,728 bytes \~ 3MB)
     * จำนวน words ทั้งหมด หารด้วยขนาด 1 Burst (32 words) 786,432 / 32 = 24,576 Burst (Hex = 0x6000) 

       * 1 ภาพต้องนับจาก **0 - 24,575** ถึงจะได้ 1 รูป 0x00000 -> 0x05FFF
   * Address Offset แต่ละภาพ

     * ใน DDR โจทย์จองพื้นที่ไว้ภาพละ 128 MB (แต่รูปใช้จริงแค่ 3MB) เพื่อให้แต่ละรูปห่างกันด้วยเลขลงตัว

       * Image #1 = 0 - 128 MB
       * Image #2 = 128 - 256 MB
       * Image #3 = 256 - 384 MB
       * Image #4 = 384 - 512 MB
     * หาระยะกระโดดต่อ 1 ภาพ (128 MB/128 Byte = 1,048,576 = 2^20 = 0x10\_0000
   * Base Address (22 บิต)

     * Image#1 (VIO="00") 0x00\_0000 (2 บิตบน = "00")
     * Image#2 (VIO="01") 0x10\_0000 (2 บิตบน = "01")
     * Image#3 (VIO="10") 0x20\_0000 (2 บิตบน = "10")
     * Image#4 (VIO="11") 0x30\_0000 (2 บิตบน = "11")
   * เพดาน FIFO

     * สัญญาณ wr\_data\_count ของ Async FIFO มี latency 1–2 cycles แปลว่าเลขที่เราอ่านได้อาจน้อยกว่าของจริงอยู่ 1–2 ตัว
     * ห้ามรอให้ WrCnt เต็มพอดีแล้วค่อยหยุด ต้องเผื่อระยะเบรกไว้ก่อนถึงเพดาน

       * U2DDataFf (256 words) หยุดเมื่อ U2DDataFfWrCnt >= 224 (เผื่อที่ว่างไว้ 32 ช่อง = 1 burst)
       * URd2HFf / D2UCmdFf (32 คำสั่ง) หยุดเมื่อ WrCnt >= 24 (เผื่อที่ว่างไว้ 8 คำสั่ง)
       * URd2HFf (512 word) อ่านจาก D2UDataFf เมื่อ URd2HFfWrCnt >= 480 (เผื่อที่ว่างไว้ 32 ช่อง = 1 burst)





* Comment

  * MemInitDone จะมีต่อจาก DDR ไป UserWrDdr, UserRdDdr แต่ไม่่มีแสดงใน Diagram



1.กำลังค้างออกแบบฝั่ง UserWrDdr ลองเช็คดูว่าเข้าใจไหมว่า data rWordCnt  rWrAddr\[21:0] มายังไง และหา Format ว่าออกแบบยังไงให้ดูเข้าใจง่าย

2.ออกแบบฝั่ง UserRdDdr 

3.เริ่มเขียน VHDL

4\.เขียน sim

5\.ทดสอบกับจอที่บ้านก่อน





