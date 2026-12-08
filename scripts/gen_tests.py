import struct

DEPTH = 256   # deve ser igual ao DEPTH da imem

def reg(r):
    return int(r.replace('x', ''))

def enc_r(funct7, rs2, rs1, funct3, rd, opcode=0x33):
    return (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def enc_i(imm, rs1, funct3, rd, opcode=0x13):
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def enc_s(imm, rs2, rs1, funct3, opcode=0x23):
    imm11_5 = (imm >> 5) & 0x7F
    imm4_0  = imm & 0x1F
    return (imm11_5 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (imm4_0 << 7) | opcode

def enc_b(imm, rs2, rs1, funct3, opcode=0x63):
    b12   = (imm >> 12) & 0x1
    b10_5 = (imm >> 5) & 0x3F
    b4_1  = (imm >> 1) & 0xF
    b11   = (imm >> 11) & 0x1
    return (b12 << 31) | (b10_5 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (b4_1 << 8) | (b11 << 7) | opcode

def enc_u(imm20, rd, opcode=0x37):
    return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | opcode

def enc_j(imm, rd, opcode=0x6F):
    b20    = (imm >> 20) & 0x1
    b10_1  = (imm >> 1) & 0x3FF
    b11    = (imm >> 11) & 0x1
    b19_12 = (imm >> 12) & 0xFF
    return (b20 << 31) | (b10_1 << 21) | (b11 << 20) | (b19_12 << 12) | (rd << 7) | opcode

def li32(rd, val):
    val = val & 0xFFFFFFFF
    lo = val & 0xFFF
    hi = (val >> 12) & 0xFFFFF
    if lo >= 0x800:
        hi = (hi + 1) & 0xFFFFF
    return [enc_u(hi, rd, 0x37), enc_i(lo, rd, 0x0, rd, 0x13)]

class Asm:
    def __init__(self):
        self.insts = []
        self.labels = {}
        self.fixups = []

    def label(self, name):
        self.labels[name] = len(self.insts) * 4

    def add(self, word):
        self.insts.append(word)

    def li(self, rd, val):
        for w in li32(rd, val):
            self.add(w)

    def branch(self, funct3, rs1, rs2, target):
        idx = len(self.insts)
        self.fixups.append(('B', idx, funct3, rs1, rs2, target))
        self.add(0)

    def jal(self, rd, target):
        idx = len(self.insts)
        self.fixups.append(('J', idx, rd, target))
        self.add(0)

    def build(self, path):
        for fix in self.fixups:
            if fix[0] == 'B':
                _, idx, funct3, rs1, rs2, target = fix
                off = self.labels[target] - (idx * 4)
                self.insts[idx] = enc_b(off, rs2, rs1, funct3)
            elif fix[0] == 'J':
                _, idx, rd, target = fix
                off = self.labels[target] - (idx * 4)
                self.insts[idx] = enc_j(off, rd)
        with open(path, 'w') as f:
            for w in self.insts:
                f.write(f"{w:08x}\n")
            for _ in range(DEPTH - len(self.insts)):   # completa com NOP (addi x0,x0,0)
                f.write("00000013\n")
        print(f"Gerado {path} ({len(self.insts)} instrucoes)")

# --- SUITE 1: ALU, Shifts, U-Type e Memória (lb/lbu/lh/lhu/lw/sb/sh/sw) ---
s1 = Asm()
# 1. LUI & AUIPC
s1.li(1, 0x12345678)
s1.add(enc_u(0x00001, 2, 0x17))          # auipc x2, 1
s1.add(enc_u(0x00000, 3, 0x17))          # auipc x3, 0
s1.add(enc_i(-4, 3, 0x0, 3))             # x3 = PC anterior (0x08)
s1.add(enc_u(0x00001, 4, 0x37))          # x4 = 0x1000
s1.add(enc_r(0x00, 4, 3, 0x0, 3))        # x3 = 0x08 + 0x1000
s1.add(enc_i(1, 0, 0x0, 30))             # x30 = 1
s1.branch(0x1, 2, 3, 'fail')             # bne x2, x3, fail

# 2. Shifts I-Type (slli, srli, srai)
s1.add(enc_i(-1, 0, 0x0, 1))             # x1 = -1 (0xFFFFFFFF)
s1.add(enc_i(4, 1, 0x1, 2))              # slli x2, x1, 4 -> 0xFFFFFFF0
s1.add(enc_i(-16, 0, 0x0, 3))            # x3 = -16
s1.add(enc_i(2, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.li(1, 0x80000000)
s1.add(enc_i(4, 1, 0x5, 2))              # srli x2, x1, 4 -> 0x08000000
s1.li(3, 0x08000000)
s1.add(enc_i(3, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.add(enc_i(0x400 | 4, 1, 0x5, 2))      # srai x2, x1, 4 -> 0xF8000000
s1.li(3, 0xF8000000)
s1.add(enc_i(4, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

# 3. SLTI & SLTIU
s1.add(enc_i(-5, 0, 0x0, 1))
s1.add(enc_i(2, 1, 0x2, 2))              # slti x2, x1, 2 -> 1
s1.add(enc_i(1, 0, 0x0, 3))
s1.add(enc_i(5, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.add(enc_i(2, 0, 0x0, 1))
s1.add(enc_i(-5, 1, 0x3, 2))             # sltiu x2, x1, -5 -> 1
s1.add(enc_i(6, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

# 4. R-Type (xor, or, and, sll, srl, sra, sub, slt, sltu)
s1.li(1, 0xF0F00000)
s1.li(2, 0x00000F0F)
s1.add(enc_r(0x00, 2, 1, 0x6, 3))        # or -> 0xF0F00F0F
s1.li(4, 0xF0F00F0F)
s1.add(enc_i(7, 0, 0x0, 30))
s1.branch(0x1, 3, 4, 'fail')

s1.add(enc_r(0x00, 2, 1, 0x4, 3))        # xor -> 0xF0F00F0F
s1.add(enc_r(0x00, 2, 3, 0x7, 5))        # and -> 0x00000F0F
s1.add(enc_r(0x00, 1, 5, 0x0, 5))        # add -> 0xF0F00F0F
s1.add(enc_i(8, 0, 0x0, 30))
s1.branch(0x1, 5, 4, 'fail')

s1.add(enc_i(4, 0, 0x0, 2))
s1.li(1, 0x80000000)
s1.add(enc_r(0x20, 2, 1, 0x5, 3))        # sra x3, x1, x2 -> 0xF8000000
s1.li(4, 0xF8000000)
s1.add(enc_i(9, 0, 0x0, 30))
s1.branch(0x1, 3, 4, 'fail')

# 5. Memória (sw, lw, lb, lbu, lh, lhu, sb, sh)
s1.li(1, 0x89ABCDEF)
s1.add(enc_s(0x40, 1, 0, 0x2))           # sw x1, 0x40(x0)
s1.add(enc_i(0x40, 0, 0x2, 2, 0x03))           # lw x2, 0x40(x0)
s1.add(enc_i(10, 0, 0x0, 30))
s1.branch(0x1, 1, 2, 'fail')

s1.add(enc_i(0x43, 0, 0x0, 2, 0x03))           # lb x2, 0x43(x0) -> 0xFFFFFF89
s1.li(3, 0xFFFFFF89)
s1.add(enc_i(11, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.add(enc_i(0x43, 0, 0x4, 2, 0x03))           # lbu x2, 0x43(x0) -> 0x00000089
s1.li(3, 0x00000089)
s1.add(enc_i(12, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.add(enc_i(0x42, 0, 0x1, 2, 0x03))           # lh x2, 0x42(x0) -> 0xFFFF89AB
s1.li(3, 0xFFFF89AB)
s1.add(enc_i(13, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.add(enc_i(0x42, 0, 0x5, 2, 0x03))           # lhu x2, 0x42(x0) -> 0x000089AB
s1.li(3, 0x000089AB)
s1.add(enc_i(14, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

s1.add(enc_i(0x55, 0, 0x0, 2))
s1.add(enc_s(0x41, 2, 0, 0x0))           # sb 0x55 em 0x41
s1.li(2, 0x1234)
s1.add(enc_s(0x40, 2, 0, 0x1))           # sh 0x1234 em 0x40 -> palavra vira 0x89AB1234
s1.add(enc_i(0x40, 0, 0x2, 2, 0x03))           # lw x2, 0x40(x0)
s1.li(3, 0x89AB1234)
s1.add(enc_i(15, 0, 0x0, 30))
s1.branch(0x1, 2, 3, 'fail')

# Sucesso!
s1.add(enc_i(0x777, 0, 0x0, 1))
s1.add(enc_s(0xFC, 1, 0, 0x2))
s1.jal(0, 'done')

s1.label('fail')
s1.add(enc_s(0xF8, 30, 0, 0x2))

s1.label('done')
s1.jal(0, 'done')
s1.build('sw/test_rv32i_alu_mem.hex')

# --- SUITE 2: Todos os 6 Branches, JAL e JALR ---
s2 = Asm()
s2.add(enc_i(5, 0, 0x0, 1))              # x1 = 5
s2.add(enc_i(5, 0, 0x0, 2))              # x2 = 5
s2.add(enc_i(-1, 0, 0x0, 3))             # x3 = -1 (0xFFFFFFFF)

# Branches tomados
s2.add(enc_i(1, 0, 0x0, 30))
s2.branch(0x0, 1, 2, 'ok_beq')
s2.jal(0, 'fail')
s2.label('ok_beq')

s2.add(enc_i(2, 0, 0x0, 30))
s2.branch(0x1, 1, 3, 'ok_bne')
s2.jal(0, 'fail')
s2.label('ok_bne')

s2.add(enc_i(3, 0, 0x0, 30))
s2.branch(0x4, 3, 1, 'ok_blt')           # -1 < 5 (signed)
s2.jal(0, 'fail')
s2.label('ok_blt')

s2.add(enc_i(4, 0, 0x0, 30))
s2.branch(0x5, 1, 3, 'ok_bge')           # 5 >= -1 (signed)
s2.jal(0, 'fail')
s2.label('ok_bge')

s2.add(enc_i(5, 0, 0x0, 30))
s2.branch(0x6, 1, 3, 'ok_bltu')          # 5 < 0xFFFFFFFF (unsigned)
s2.jal(0, 'fail')
s2.label('ok_bltu')

s2.add(enc_i(6, 0, 0x0, 30))
s2.branch(0x7, 3, 1, 'ok_bgeu')          # 0xFFFFFFFF >= 5 (unsigned)
s2.jal(0, 'fail')
s2.label('ok_bgeu')

# Branches NÃO tomados
s2.add(enc_i(7, 0, 0x0, 30))
s2.branch(0x0, 1, 3, 'fail')
s2.branch(0x1, 1, 2, 'fail')
s2.branch(0x4, 1, 3, 'fail')
s2.branch(0x5, 3, 1, 'fail')
s2.branch(0x6, 3, 1, 'fail')
s2.branch(0x7, 1, 3, 'fail')

# JAL & JALR
s2.add(enc_i(8, 0, 0x0, 30))
s2.jal(4, 'subrotina')
s2.jal(0, 'fail')                        # Não deve executar

s2.label('subrotina')
s2.add(enc_i(12, 4, 0x0, 5))             # x5 = x4 + 12 -> 0x84 (instrução após o jalr da rotina)
s2.add(enc_i(0, 5, 0x0, 4, 0x67))        # jalr x4, 0(x5)

s2.add(enc_i(0x777, 0, 0x0, 1))
s2.add(enc_s(0xFC, 1, 0, 0x2))
s2.jal(0, 'done')

s2.label('fail')
s2.add(enc_s(0xF8, 30, 0, 0x2))

s2.label('done')
s2.jal(0, 'done')
s2.build('sw/test_rv32i_ctrl.hex')

# --- SUITE 3: JALR com rd == rs1 e bit 0 do alvo ---
s3 = Asm()
s3.add(enc_i(1, 0, 0x0, 30))             # 0x00 x30 = 1
s3.add(enc_i(0x10, 0, 0x0, 1))           # 0x04 x1 = 0x10 (alvo)
s3.add(enc_i(0, 1, 0x0, 1, 0x67))        # 0x08 jalr x1, 0(x1)  (rd == rs1) -> pula p/ 0x10, x1 = 0x0C
s3.jal(0, 'fail')                        # 0x0C não deve executar
s3.label('tgt1')                         # 0x10
assert s3.labels['tgt1'] == 0x10
s3.add(enc_i(0x0C, 0, 0x0, 2))           # x2 = 0x0C (link esperado)
s3.branch(0x1, 1, 2, 'fail')             # bne x1, x2, fail

s3.add(enc_i(2, 0, 0x0, 30))             # 0x18 x30 = 2
s3.add(enc_i(0x29, 0, 0x0, 1))           # 0x1C x1 = 0x29 (alvo com bit 0 = 1)
s3.add(enc_i(0, 1, 0x0, 3, 0x67))        # 0x20 jalr x3, 0(x1) -> deve ir p/ 0x28 (bit 0 zerado); x3 = 0x24
s3.jal(0, 'fail')                        # 0x24 não deve executar
s3.label('tgt2')                         # 0x28
assert s3.labels['tgt2'] == 0x28
s3.add(enc_u(0, 4, 0x17))                # auipc x4, 0 -> x4 = PC (deve ser 0x28, não 0x29)
s3.add(enc_i(0x24, 0, 0x0, 2))           # x2 = 0x24 (link esperado)
s3.branch(0x1, 3, 2, 'fail')             # bne x3, x2, fail
s3.add(enc_i(0x28, 0, 0x0, 2))           # x2 = 0x28
s3.branch(0x1, 4, 2, 'fail')             # bne x4, x2, fail

s3.add(enc_i(0x777, 0, 0x0, 1))
s3.add(enc_s(0xFC, 1, 0, 0x2))
s3.jal(0, 'done')

s3.label('fail')
s3.add(enc_s(0xF8, 30, 0, 0x2))

s3.label('done')
s3.jal(0, 'done')
s3.build('sw/test_rv32i_jalr.hex')