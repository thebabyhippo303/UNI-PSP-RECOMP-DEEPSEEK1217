/* Dev-only PGD data decryptor for input preparation (libkirk amctrl + KIRK engine). Not part of the port. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "kirk_engine.h"
#include "amctrl.h"

static int hexval(int c) { if (c >= '0' && c <= '9') return c - '0'; if (c >= 'a' && c <= 'f') return c - 'a' + 10; if (c >= 'A' && c <= 'F') return c - 'A' + 10; return -1; }

int main(int argc, char** argv) {
  if (argc != 4) { fprintf(stderr, "usage: %s in.pgd out.bin vkey_hex32\n", argv[0]); return 2; }
  const char* vhex = argv[3];
  if (strlen(vhex) != 32) { fprintf(stderr, "vkey must be 32 hex chars\n"); return 2; }
  u8 vkey[16];
  for (int i = 0; i < 16; i++) vkey[i] = (u8)((hexval(vhex[2*i]) << 4) | hexval(vhex[2*i+1]));
  FILE* in = fopen(argv[1], "rb");
  if (!in) { perror("open in"); return 1; }
  u8 header[0x90];
  if (fread(header, 1, 0x90, in) != 0x90) { fprintf(stderr, "short header\n"); return 1; }
  KirkState* kirk = calloc(1, sizeof *kirk);
  if (kirk_init(kirk) != 0) { fprintf(stderr, "kirk_init failed\n"); return 1; }
  PGD_DESC* pgd = pgd_open(kirk, header, 2, vkey);
  if (!pgd) { fprintf(stderr, "pgd_open failed (vkey or header)\n"); return 1; }
  fprintf(stderr, "PGD data_size=%u block_size=%u data_offset=%u blocks=%u\n", pgd->data_size, pgd->block_size, pgd->data_offset, pgd->block_nr);
  FILE* out = fopen(argv[2], "wb");
  if (!out) { perror("open out"); return 1; }
  u32 done = 0;
  for (u32 b = 0; b < pgd->block_nr; b++) {
    u32 off = pgd->data_offset + b * pgd->block_size;
    if (fseek(in, (long)off, SEEK_SET) != 0) { fprintf(stderr, "seek failed\n"); return 1; }
    size_t got = fread(pgd->block_buf, 1, pgd->block_size, in);
    if (got < pgd->block_size) memset(pgd->block_buf + got, 0, pgd->block_size - got);
    if (pgd_decrypt_block(kirk, pgd, (int)b) != (int)pgd->block_size) { fprintf(stderr, "decrypt block %u failed\n", b); return 1; }
    u32 n = pgd->block_size;
    if (done + n > pgd->data_size) n = pgd->data_size - done;
    if (n) fwrite(pgd->block_buf, 1, n, out);
    done += n;
  }
  fclose(out); fclose(in);
  pgd_close(pgd); free(kirk);
  fprintf(stderr, "wrote %u bytes\n", done);
  return 0;
}
