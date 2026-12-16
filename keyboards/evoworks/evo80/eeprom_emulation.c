/*
 * eeprom_emulation.c — QMK byte/word/dword EEPROM accessor shim for Evo80.
 *
 * With EEPROM_DRIVER=none (see rules.mk), QMK provides no EEPROM driver, but
 * QMK core (nvm_eeconfig, keyboard, via, dynamic_keymap) still calls the
 * byte/word/dword accessors. essemi_soc's es_api_shim.c only implements the
 * block/user variants. This shim implements the full accessor API on top of a
 * RAM buffer backed by essemi_soc's es_eeprom persistent store.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <stdbool.h>

#ifndef EEPROM_SIZE
#error "EEPROM_SIZE must be defined (keymap config.h)"
#endif

/* essemi_soc persistent store. es_eeprom_read/write are not standalone
 * symbols — essemi_soc exposes es_eeprom_set_hooks() plus the block/user API.
 * Use the user-facing block API (eeprom_read_block_user / eeprom_write_block_user
 * from es_api_shim) for persistence. */
extern void eeprom_read_block_user(void *buf, const void *addr, size_t len);
extern void eeprom_write_block_user(const void *buf, void *addr, size_t len);

static uint8_t eeprom_buf[EEPROM_SIZE];
static int eeprom_inited = 0;

static void eeprom_ensure(void) {
    if (!eeprom_inited) {
        eeprom_read_block_user(eeprom_buf, (void *)0, sizeof(eeprom_buf));
        eeprom_inited = 1;
    }
}

static void eeprom_flush(uint32_t addr, uint16_t len) {
    eeprom_write_block_user(&eeprom_buf[addr], (void *)addr, len);
}

/* QMK nvm_eeconfig calls eeprom_driver_format() on eeconfig disable/erase. */
void eeprom_driver_format(bool erase) { (void)erase; }

uint8_t eeprom_read_byte(const uint8_t *p) {
    eeprom_ensure();
    return eeprom_buf[(uintptr_t)p];
}

void eeprom_update_byte(uint8_t *p, uint8_t d) {
    eeprom_ensure();
    uintptr_t a = (uintptr_t)p;
    if (eeprom_buf[a] != d) {
        eeprom_buf[a] = d;
        eeprom_flush((uint32_t)a, 1);
    }
}

void eeprom_write_byte(uint8_t *p, uint8_t d) { eeprom_update_byte(p, d); }

uint16_t eeprom_read_word(const uint16_t *p) {
    eeprom_ensure();
    uintptr_t a = (uintptr_t)p;
    uint16_t v;
    memcpy(&v, &eeprom_buf[a], 2);
    return v;
}

void eeprom_update_word(uint16_t *p, uint16_t d) {
    eeprom_ensure();
    uintptr_t a = (uintptr_t)p;
    uint16_t o;
    memcpy(&o, &eeprom_buf[a], 2);
    if (o != d) {
        memcpy(&eeprom_buf[a], &d, 2);
        eeprom_flush((uint32_t)a, 2);
    }
}

void eeprom_write_word(uint16_t *p, uint16_t d) { eeprom_update_word(p, d); }

uint32_t eeprom_read_dword(const uint32_t *p) {
    eeprom_ensure();
    uintptr_t a = (uintptr_t)p;
    uint32_t v;
    memcpy(&v, &eeprom_buf[a], 4);
    return v;
}

void eeprom_update_dword(uint32_t *p, uint32_t d) {
    eeprom_ensure();
    uintptr_t a = (uintptr_t)p;
    uint32_t o;
    memcpy(&o, &eeprom_buf[a], 4);
    if (o != d) {
        memcpy(&eeprom_buf[a], &d, 4);
        eeprom_flush((uint32_t)a, 4);
    }
}

void eeprom_write_dword(uint32_t *p, uint32_t d) { eeprom_update_dword(p, d); }

/* essemi_soc's es_api_shim.c provides eeprom_read_block / eeprom_write_block
 * (and del_key_from_report) — do NOT redefine those. But it does NOT provide
 * eeprom_update_block, which QMK core (nvm_eeconfig, eeconfig_flush, dynamic
 * keymap) calls. Provide it here on top of es_api_shim's eeprom_write_block. */
extern void eeprom_write_block(const void *buf, void *addr, size_t len);
void eeprom_update_block(const void *src, void *dst, size_t len) {
    eeprom_write_block(src, dst, len);
}
