MCU_FAMILY = ES32
MCU_SERIES = FS026
BOOTLOADER = custom
MCU_LDSCRIPT = FS026
MCU_STARTUP = FS026
BOARD = FS026
MCU  = cortex-m0
ARMV = 6

EEPROM_CUSTOM = custom
EEPROM_DRIVER = custom
NO_USB_STARTUP_CHECK = yes
BLUETOOTH_CUSTOM = yes

KEY_LOCK_ENABLE = yes
DYNAMIC_MACRO_ENABLE = yes
CONSOLE_ENABLE = no
MUSIC_ENABLE = no
OLED_ENABLE = no
SKIP_DEBUG_INFO = yes
DEBUG_ENABLE = no

DEBOUNCE_TYPE = asym_eager_defer_pk
SRC += features/layer_lock.c
SRC += features/select_word.c

# --- Essemi md_* HAL + open-source SoC layer -------------------------------
# ES32_MD_HAL_DIR: path to the Essemi SDK md_* HAL sources
#   (e.g. .../ES32_SDK-V1.31/Drivers/MD/ES32F0283).
# ESSEMI_SOC_DIR:  path to the open-source essemi_soc replacement for the
#   closed-source librdrcommon.a (this repo's essemi_soc/).
# When set, the md_* HAL .c files and essemi_soc sources are compiled in, and
# the build links essemi_soc instead of librdrcommon.a (handled in
# builddefs/common_features.mk via the ESSEMI_SOC_DIR guard).
ifneq ($(strip $(ES32_MD_HAL_DIR)),)
  SRC += $(ES32_MD_HAL_DIR)/Source/md_spi.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_gpio.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_adc.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_fc.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_dma.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_rcu.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_syscfg.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_rtc.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_tick.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_uart.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_i2c.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_timer.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_utils.c
  SRC += $(ES32_MD_HAL_DIR)/Source/md_csu.c
  INC_PATH += $(ES32_MD_HAL_DIR)/Include
endif

ifneq ($(strip $(ESSEMI_SOC_DIR)),)
  SRC += $(ESSEMI_SOC_DIR)/src/essemi_soc.c
  SRC += $(ESSEMI_SOC_DIR)/src/mode_manager.c
  SRC += $(ESSEMI_SOC_DIR)/src/spi_driver.c
  SRC += $(ESSEMI_SOC_DIR)/src/hid_reports.c
  SRC += $(ESSEMI_SOC_DIR)/src/eeprom_driver.c
  SRC += $(ESSEMI_SOC_DIR)/src/battery.c
  SRC += $(ESSEMI_SOC_DIR)/src/led_effects.c
  SRC += $(ESSEMI_SOC_DIR)/src/power_manager.c
  SRC += $(ESSEMI_SOC_DIR)/src/key_handler.c
  SRC += $(ESSEMI_SOC_DIR)/src/kbcu.c
  INC_PATH += $(ESSEMI_SOC_DIR)/include
  # NOTE: we do NOT modify lib/rdr_lib/rdr_common.h. The firmware compiles
  # against the ORIGINAL rdr_common.h declarations and links against our
  # essemi_soc objects, which are symbol- and layout-compatible with it
  # (Keyboard_Info_t / Keyboard_Status_t / function signatures verified).
  # So no preprocessor delegation is needed here.
endif