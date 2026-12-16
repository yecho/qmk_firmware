MCU_FAMILY = ES32
MCU_SERIES = FS026
BOOTLOADER = custom
MCU_LDSCRIPT = FS026
MCU_STARTUP = FS026
BOARD = FS026
MCU  = cortex-m0
ARMV = 6

EEPROM_CUSTOM = custom
# EEPROM_DRIVER = custom makes common_features.mk define -DEEPROM_CUSTOM (which
# platforms/eeprom.h uses for TOTAL_EEPROM_BYTE_COUNT via EEPROM_SIZE) BUT it
# also compiles drivers/eeprom/eeprom_driver.c, whose eeprom_driver.h collides
# by name with essemi_soc's. Instead: EEPROM_DRIVER = none (so NO QMK EEPROM
# driver source is compiled and no -DEEPROM_DRIVER/-DEEPROM_* is set), and we
# define -DEEPROM_CUSTOM manually in OPT_DEFS below so platforms/eeprom.h takes
# the EEPROM_CUSTOM branch. essemi_soc's es_api_shim.c provides
# eeprom_driver_init / eeprom_read_block / eeprom_write_block / del_key_from_report.
EEPROM_DRIVER = none
OPT_DEFS += -DEEPROM_CUSTOM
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
# NOTE: features/layer_lock.c is intentionally NOT compiled — QMK 0.35 has a
# built-in layer lock (LAYER_LOCK_ENABLE in config.h pulls in quantum/layer_lock).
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
  # The Essemi SDK md_* HAL sources are vendor code that does not satisfy QMK's
  # strict warning set (-Werror=comment, -Werror=strict-prototypes,
  # -Werror=unused-variable, -Werror=format, ...). These are false positives in
  # vendor headers/sources we cannot fix from here, so relax warnings for this
  # MCU build only. (This must live in the keyboard rules.mk, not
  # platforms/chibios/mcu_selection.mk: that file's FS026 block matches on
  # findstring FS026 $(MCU), but MCU is cortex-m0 here, so the block never runs.)
  EXTRAFLAGS += -Wno-comment -Wno-strict-prototypes -Wno-unused-variable -Wno-unused-but-set-variable -Wno-format
  # NOTE: the md_* HAL .c sources are ALREADY compiled by chibios-contrib's
  # startup_FS026.mk (os/common/ext/CMSIS/ES32/FS026/md/*.c) — they are
  # byte-identical to the Essemi SDK copies. Adding the SDK .c files here as
  # well would produce multiple-definition link errors. We only need the SDK
  # INCLUDE dir (for the md_*.h headers the ChibiOS LLD drivers reference) and
  # the device-header shims below.
  EXTRAINCDIRS += $(ES32_MD_HAL_DIR)/Include
  # The md_* HAL #include "es32f0283.h" / "system_es32f0283.h", but the
  # ChibiOS FS026 port ships the IDENTICAL device headers under different
  # names (fs026.h / system_fs026.h; the reg_*.h are byte-identical). Rather
  # than pull in the Essemi SDK CMSIS tree (which would duplicate the device
  # headers and collide with ChibiOS's fs026.h), create thin forwarding
  # headers in the build dir that just #include the ChibiOS equivalents.
  ES32_SHIM_DIR := $(INTERMEDIATE_OUTPUT)/essemi_shim
  $(shell mkdir -p $(ES32_SHIM_DIR) 2>/dev/null)
  $(shell printf '#pragma once\n#include "fs026.h"\n' > $(ES32_SHIM_DIR)/es32f0283.h 2>/dev/null)
  $(shell printf '#pragma once\n#include "system_fs026.h"\n' > $(ES32_SHIM_DIR)/system_es32f0283.h 2>/dev/null)
  # Self-healing fix for an upstream chibios-contrib bug: system_fs026.h has a
  # mismatched header guard (#ifndef __SYSTEM_FS026_H__ but #define
  # __SYSTEM_ES32F0283_H__), which trips -Werror=header-guard and breaks the
  # FS026 build. chibios-contrib is pinned to an upstream commit, so a local
  # edit would be lost on `git submodule update`. Repair it in-place on every
  # build instead (idempotent: only rewrites when the bug is present).
  # TODO: upstream this one-line fix to qmk/ChibiOS-Contrib and bump the pin,
  #       then this shell line can be removed.
  # NOTE: use $(TOP_DIR)/lib/chibios-contrib directly — CHIBIOS_CONTRIB is only
  # defined later in platforms/chibios/platform.mk, so it is empty here.
  $(shell f="$(TOP_DIR)/lib/chibios-contrib/os/common/ext/CMSIS/ES32/FS026/system_fs026.h"; \
          if [ -f "$$f" ] && grep -q '__SYSTEM_ES32F0283_H__' "$$f"; then \
              sed -i.bak 's/#define __SYSTEM_ES32F0283_H__/#define __SYSTEM_FS026_H__/' "$$f" && rm -f "$$f.bak"; \
          fi 2>/dev/null)
  # quantum/keyboard.c, quantum/nvm/eeprom/nvm_eeconfig.c etc. include
  # "eeprom_driver.h" and call eeprom_driver_init()/eeprom_driver_format().
  # essemi_soc provides those symbols, but its eeprom_driver.h only declares
  # es_eeprom_*. Put a header in the shim dir (searched before essemi_soc/include
  # and drivers/eeprom) that pulls in essemi_soc's eeprom_driver.h via its full
  # path AND declares the QMK-facing eeprom_driver_* API, so QMK core files
  # compile against essemi_soc's EEPROM layer without a recursive self-include.
  $(shell printf '#pragma once\n#include "$(ESSEMI_SOC_DIR)/include/eeprom_driver.h"\n#include <stdbool.h>\nvoid eeprom_driver_init(void);\nvoid eeprom_driver_format(bool erase);\nvoid eeprom_driver_erase(void);\n' > $(ES32_SHIM_DIR)/eeprom_driver.h 2>/dev/null)
  EXTRAINCDIRS += $(ES32_SHIM_DIR)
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
  SRC += $(ESSEMI_SOC_DIR)/src/es_api_shim.c
  SRC += keyboards/evoworks/evo80/eeprom_emulation.c
  EXTRAINCDIRS += $(ESSEMI_SOC_DIR)/include
  # quantum/keyboard.c includes "eeprom_driver.h" under #ifdef EEPROM_DRIVER and
  # calls eeprom_driver_init(). essemi_soc provides that symbol (es_api_shim.c),
  # but its eeprom_driver.h only declares es_eeprom_* — not eeprom_driver_init.
  # Declare it here so QMK's keyboard_setup() sees the prototype. (The actual
  # definition lives in essemi_soc/src/es_api_shim.c.)
  OPT_DEFS += -DEEPROM_DRIVER
  # NOTE: we do NOT modify lib/rdr_lib/rdr_common.h. The firmware compiles
  # against the ORIGINAL rdr_common.h declarations and links against our
  # essemi_soc objects, which are symbol- and layout-compatible with it
  # (Keyboard_Info_t / Keyboard_Status_t / function signatures verified).
  # So no preprocessor delegation is needed here.
endif