# 🚀 EE2003 Digital Design – Week 10 İlerleme ve Görev Dağılımı
**Proje:** Temperature Sensor Application (Grup 3)  
**Hedef:** İlk Tasarımın Hazırlanması, Temel VHDL Modüllerinin Kodlanması, RTL Şeması ve Baseline Simülasyonlar

---

## 📋 10. Hafta Genel Hedeflerimiz
Lab kılavuzu ve proje teklifimiz doğrultusunda bu hafta laboratuvarda hocaya şu 3 temel çıktıyı sunmamız gerekiyor:
1. **Temel VHDL Modülleri:** Sentezlenebilir (synthesizable) ve hatasız derlenen çekirdek modüller (`input_sync`, `temp_mux`, `thermal_ctrl_fsm`, `pwm_gen`, `led_buzzer_ctrl`).
2. **RTL Devre Şeması:** Vivado *Elaborated Design* üzerinden çıkarılmış; Flip-Flop, Counter, MUX ve Comparator bloklarını gösteren devre şeması.
3. **Baseline Simülasyonlar:** Test modu (`SW15 = 1`) aktifken sıcaklık geçişlerini, $1^\circ\text{C}$ histerezis davranışını ve `CRITICAL` durum kilitlemesini doğrulayan Vivado dalga formu (waveform) çıktıları.

---

## 👥 Ekip İçi Görev Dağılımı

### 1. Ömer Arda Sevim – *Project Lead & System Architect*
* **Görevler:**
  * Tüm alt modüllerin port isimlerinin, sinyal yönlerinin ve bit genişliklerinin blok diyagramla birebir uyumlu olmasını denetlemek.
  * Vivado projesinin klasör ve modül hiyerarşisini (`top_thermal_system` altında alt modüller) düzenlemek.
  * Lab sunumu için Vivado RTL şemasını ve simülasyon ekran görüntülerini derleyip sunum akışını hazırlamak.
* **Teslimat:** Düzenlenmiş Vivado proje iskeleti ve lab sunum dokümantasyonu.

### 2. Mehmet Ali Şimşek – *Control Unit & FSM Designer*
* **Görevler:**
  * `thermal_ctrl_fsm.vhd` modülünü **iki süreçli (two-process)** Moore FSM yapısında kodlamak (senkron durum kaydedicisi + kombinasyonel sonraki durum/çıkış mantığı).
  * 5 durumu (`IDLE`: `000`, `SAFE`: `001`, `WARM`: `010`, `HOT`: `011`, `CRITICAL`: `100`) ve eşik değerlerini ($30^\circ\text{C}$, $35^\circ\text{C}$, $45^\circ\text{C}$) tanımlamak.
  * Aşağı yönlü geçişlerde $1^\circ\text{C}$ histerezis mantığını (`WARM` $\rightarrow$ `SAFE` için $T \le 29^\circ\text{C}$, `HOT` $\rightarrow$ `WARM` için $T \le 34^\circ\text{C}$) eklemek.
  * `CRITICAL` durumuna geçildiğinde sıcaklık düşse bile fanın kapalı kilitli (latched) kalmasını ve yalnızca `BTNC = 1` veya `SW0 = 0` ile `IDLE` durumuna dönmesini sağlamak.
* **Teslimat:** `thermal_ctrl_fsm.vhd` dosyası.

### 3. Muhammed Ali Akyol – *Datapath & Logic Module Designer*
* **Görevler:**
  * `input_sync.vhd`: `SW0`, `SW1`, `BTNC`, `SW15` ve `SW14–SW9` girişleri için 2 aşamalı D Flip-Flop senkronizörlerini yazmak.
  * `temp_mux.vhd`: `SW15` seçici sinyaline göre DHT11 canlı verisi ile 6-bit test sıcaklığı (`00` & `SW14–SW9`) arasında seçim yapan 2-to-1 8-bit MUX modülünü kodlamak.
  * `pwm_gen.vhd`: 100 MHz saat ile çalışan 10-bit serbest sayıcı ve Duty-Cycle MUX kullanarak `%0` (OFF), `%50` (SLOW) ve `~%100` (FAST) `FAN_PWM` çıkışlarını üretmek.
  * `led_buzzer_ctrl.vhd`: 1 Hz (sarı LED), 4 Hz (kırmızı LED) ve periyodik bip (CRITICAL buzzer) saat bölücü sayaçlarını ve çıkış DEMUX mantığını kodlamak.
* **Teslimat:** `input_sync.vhd`, `temp_mux.vhd`, `pwm_gen.vhd` ve `led_buzzer_ctrl.vhd` dosyaları.

### 4. Vahip Kutay Bulut – *Hardware Implementation & Integration Lead*
* **Görevler:**
  * Üst seviye bağlantı dosyası olan `top_thermal_system.vhd` şablonunu oluşturup yazılan alt modülleri port-map ile birleştirmek (DHT11 ve LCD pinlerini şimdilik dummy/sabit test sinyalleriyle bağlamak).
  * Digilent Basys 3 kartı için `basys3_constraints.xdc` pin dosyasını hazırlamak (`CLK_100MHz`, switchler, `BTNC` ve dahili/harici LED-Buzzer-PWM pin atamaları).
  * Donanım bileşenlerinin (DHT11, 16x2 LCD, L298N/MOSFET sürücü, 1N4007 diyot, 220 $\Omega$ dirençler, 10 k$\Omega$ potansiyometre) fiziksel bağlantı şemasını ve tedarik kontrolünü tamamlamak.
* **Teslimat:** `top_thermal_system.vhd` ve `basys3_constraints.xdc` dosyaları.

### 5. Can Arda Ceylan – *Simulation & Verification Engineer*
* **Görevler:**
  * `thermal_ctrl_fsm`, `pwm_gen` ve `led_buzzer_ctrl` modülleri için birim testbench (`_tb.vhd`) dosyalarını yazmak.
  * Üst seviye sistem testbench'inde `SW15 = 1` test modunu aktif ederek sıcaklığı $28^\circ\text{C} \rightarrow 46^\circ\text{C} \rightarrow 28^\circ\text{C}$ aralığında süpürmek (sweep).
  * Histerezis sınırlarını ($30^\circ\text{C}/29^\circ\text{C}$ ve $35^\circ\text{C}/34^\circ\text{C}$), `CRITICAL` kilitlemesini ve `BTNC` reset davranışını simülasyon dalga formlarında doğrulamak.
* **Teslimat:** Testbench dosyaları ve doğrulama dalga formu (waveform) ekran görüntüleri.

---

## ⚙️ Ortak Kodlama Standartları (Entegrasyon Sorunu Yaşamamak İçin)
* **Tek Saat Alanı (Single Clock Domain):** Tüm senkron bloklar yalnızca `CLK_100MHz` yükselen kenarında (`rising_edge(CLK_100MHz)`) tetiklenecektir. *Gated clock* kesinlikle kullanılmayacaktır.
* **Durum Kodlaması (3-Bit State Vector):**
  * `IDLE`: `"000"`
  * `SAFE`: `"001"`
  * `WARM`: `"010"`
  * `HOT`: `"011"`
  * `CRITICAL`: `"100"`
  * Kullanılmayan durumlar (`"101"`, `"110"`, `"111"`) güvenli kurtarma (safe fallback) olarak `IDLE` durumuna yönlendirilecektir.
* **Sıcaklık Veri Tipi:** Tüm sıcaklık sinyalleri 8-bit `std_logic_vector(7 downto 0)` (`unsigned` karşılaştırma ile $0\text{–}63^\circ\text{C}$ aralığında) olarak taşınacaktır.

---

## ⏳ Zaman Planı
* **Kodlama Teslimi:** Alt modüllerin (`fsm`, `mux`, `pwm`, `led_buzzer`, `sync`) tamamlanıp ortak repoya/klasöre yüklenmesi.
* **Entegrasyon & Simülasyon:** `top_thermal_system` birleştirmesi, sentez kontrolü ve simülasyon testlerinin tamamlanması.
* **Lab Günü:** RTL şeması, VHDL kodları ve simülasyon sonuçlarının hocaya sunumu.
