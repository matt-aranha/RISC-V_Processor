# =============================================================================
# sierpinski.asm  --  Triangulo de Sierpinski recursivo em assembly RISC-V RV32I
# Traducao manual de sw/sierpinski.c  (ABI ilp32: a0-a2 args, ra retorno, sp pilha)
#
# Pseudo-instrucoes usadas (expansao em RV32I):
#   li  rd, imm   -> addi rd, zero, imm   (ou lui + addi se imm > 12 bits)
#   mv  rd, rs    -> addi rd, rs, 0
#   j   rotulo    -> jal  zero, rotulo
#   ret           -> jalr zero, 0(ra)
#
# Mapa de memoria deste processador (ver rtl/top.v):
#   0x00000000 - 0x00000FFF : RAM de dados (4 KB)  -> tela[32][64] em 0x000-0x7FF,
#                                                     pilha no topo (sp = 0x1000)
#   0x10000000              : saida de caractere (putchar) - escrita de 1 byte
#   0x10000004              : parada da simulacao  - escrita de qualquer valor
# =============================================================================

        .equ ALTURA,    32              # ALTURA  = 32 linhas
        .equ LARGURA,   64              # LARGURA = 64 colunas (potencia de 2: indice = y << 6)
        .equ TELA,      0x00000000      # endereco base da matriz tela[ALTURA][LARGURA]
        .equ UART_TX,   0x10000000      # porta de saida de caractere (putchar)
        .equ HALT,      0x10000004      # porta de parada

        .text                           # codigo comeca no endereco 0 (imem)
        .globl _start                   # ponto de entrada visivel ao linker

# ---------------------------------------------------------------------------
# _start: inicializa a pilha, chama main() e para o processador
# ---------------------------------------------------------------------------
_start:
        lui   sp, 0x1                   # sp = 0x00001000 (topo da RAM de 4 KB; pilha cresce para baixo)
        jal   ra, main                  # chama main(); ra = endereco da proxima instrucao
        lui   t0, %hi(HALT)             # t0 = parte alta de 0x10000004 (0x10000000)
        sw    a0, %lo(HALT)(t0)         # escreve o retorno de main em HALT: sinaliza fim da execucao
fim:
        j     fim                       # laco infinito de seguranca (nunca deve ser alcancado alem da parada)

# ---------------------------------------------------------------------------
# void putchar(int c)  -- a0 = caractere; envia o byte menos significativo a porta UART_TX
# Funcao folha: nao usa pilha
# ---------------------------------------------------------------------------
putchar:
        lui   t0, %hi(UART_TX)          # t0 = 0x10000000 (endereco da porta de saida)
        sb    a0, %lo(UART_TX)(t0)      # escreve o byte de a0 na porta: o caractere aparece na saida
        ret                             # retorna ao chamador (jalr zero, 0(ra))

# ---------------------------------------------------------------------------
# void limpar_tela()  -- preenche tela[i][j] com ' ' (32)
# Funcao folha: nao usa pilha. t0 = i, t1 = j, t2 = endereco, t3 = ALTURA, t4 = LARGURA, t5 = ' '
# ---------------------------------------------------------------------------
limpar_tela:
        li    t3, ALTURA                # t3 = 32 (limite de i)
        li    t4, LARGURA               # t4 = 64 (limite de j)
        li    t5, 32                    # t5 = 32 = codigo ASCII de ' ' (espaco)
        li    t0, 0                     # i = 0
limpar_i:
        bge   t0, t3, limpar_fim        # se i >= ALTURA, termina o laco externo
        li    t1, 0                     # j = 0
limpar_j:
        bge   t1, t4, limpar_prox_i     # se j >= LARGURA, termina o laco interno
        slli  t2, t0, 6                 # t2 = i * 64   (LARGURA = 2^6, multiplicacao vira deslocamento)
        add   t2, t2, t1                # t2 = i * 64 + j   (indice linear na matriz)
        li    t6, TELA                  # t6 = endereco base de tela
        add   t2, t2, t6                # t2 = &tela[i][j]  (cada elemento tem 1 byte)
        sb    t5, 0(t2)                 # tela[i][j] = ' '
        addi  t1, t1, 1                 # j++
        j     limpar_j                  # volta ao teste do laco interno
limpar_prox_i:
        addi  t0, t0, 1                 # i++
        j     limpar_i                  # volta ao teste do laco externo
limpar_fim:
        ret                             # retorna ao chamador

# ---------------------------------------------------------------------------
# void imprimir_tela()  -- putchar(tela[i][j]) para todo i,j; putchar('\n') ao fim de cada linha
# Chama putchar: precisa salvar ra e os registradores salvos s0 (i) e s1 (j)
# Frame de 16 bytes: [sp+12]=ra, [sp+8]=s0, [sp+4]=s1
# ---------------------------------------------------------------------------
imprimir_tela:
        addi  sp, sp, -16               # aloca frame de 16 bytes na pilha
        sw    ra, 12(sp)                # salva o endereco de retorno
        sw    s0, 8(sp)                 # salva s0 (usado como i)
        sw    s1, 4(sp)                 # salva s1 (usado como j)
        li    s0, 0                     # i = 0
imprimir_i:
        li    t0, ALTURA                # t0 = 32
        bge   s0, t0, imprimir_fim      # se i >= ALTURA, termina
        li    s1, 0                     # j = 0
imprimir_j:
        li    t0, LARGURA               # t0 = 64
        bge   s1, t0, imprimir_nl       # se j >= LARGURA, imprime o '\n'
        slli  t1, s0, 6                 # t1 = i * 64
        add   t1, t1, s1                # t1 = i * 64 + j
        li    t2, TELA                  # t2 = endereco base de tela
        add   t1, t1, t2                # t1 = &tela[i][j]
        lb    a0, 0(t1)                 # a0 = tela[i][j]  (char com sinal, como em C)
        jal   ra, putchar               # putchar(tela[i][j])
        addi  s1, s1, 1                 # j++
        j     imprimir_j                # volta ao teste do laco interno
imprimir_nl:
        li    a0, 10                    # a0 = 10 = '\n'
        jal   ra, putchar               # putchar('\n')
        addi  s0, s0, 1                 # i++
        j     imprimir_i                # volta ao teste do laco externo
imprimir_fim:
        lw    ra, 12(sp)                # restaura o endereco de retorno
        lw    s0, 8(sp)                 # restaura s0
        lw    s1, 4(sp)                 # restaura s1
        addi  sp, sp, 16                # libera o frame
        ret                             # retorna ao chamador

# ---------------------------------------------------------------------------
# void sierpinski(int x, int y, int tamanho)   a0 = x, a1 = y, a2 = tamanho
# Frame de 16 bytes: [sp+12]=ra, [sp+8]=x, [sp+4]=y, [sp+0]=metade
# (x, y, metade precisam sobreviver as chamadas recursivas, que alteram a0-a2)
# ---------------------------------------------------------------------------
sierpinski:
        li    t0, 1                     # t0 = 1
        beq   a2, t0, sier_base         # if (tamanho == 1) -> caso base: desenha o ponto
        beq   a2, zero, sier_ret        # else if (tamanho == 0) -> retorna sem fazer nada

        addi  sp, sp, -16               # aloca o frame de 16 bytes
        sw    ra, 12(sp)                # salva ra (sera sobrescrito pelas chamadas jal)
        sw    a0, 8(sp)                 # salva x
        sw    a1, 4(sp)                 # salva y

        srli  t1, a2, 31                # t1 = bit de sinal de tamanho (1 se negativo, 0 caso contrario)
        add   t1, t1, a2                # t1 = tamanho + sinal  (ajuste p/ dividir com arredondamento a zero)
        srai  t1, t1, 1                 # t1 = metade = tamanho / 2  (divisao com sinal por 2)
        sw    t1, 0(sp)                 # salva metade

        # 1. Triangulo do topo: sierpinski(x, y, metade)
        mv    a2, t1                    # a2 = metade  (a0 = x e a1 = y ja estao nos registradores)
        jal   ra, sierpinski            # chamada recursiva 1

        # 2. Triangulo inferior esquerdo: sierpinski(x - metade, y + metade, metade)
        lw    t1, 0(sp)                 # recarrega metade (a chamada anterior pode ter alterado t1)
        lw    a0, 8(sp)                 # recarrega x
        lw    a1, 4(sp)                 # recarrega y
        sub   a0, a0, t1                # a0 = x - metade
        add   a1, a1, t1                # a1 = y + metade
        mv    a2, t1                    # a2 = metade
        jal   ra, sierpinski            # chamada recursiva 2

        # 3. Triangulo inferior direito: sierpinski(x + metade, y + metade, metade)
        lw    t1, 0(sp)                 # recarrega metade
        lw    a0, 8(sp)                 # recarrega x
        lw    a1, 4(sp)                 # recarrega y
        add   a0, a0, t1                # a0 = x + metade
        add   a1, a1, t1                # a1 = y + metade
        mv    a2, t1                    # a2 = metade
        jal   ra, sierpinski            # chamada recursiva 3

        lw    ra, 12(sp)                # restaura o endereco de retorno
        addi  sp, sp, 16                # libera o frame
sier_ret:
        ret                             # retorna ao chamador (usado tambem pelo caso tamanho == 0)

sier_base:                              # caso base: tamanho == 1
        slli  t1, a1, 6                 # t1 = y * 64
        add   t1, t1, a0                # t1 = y * 64 + x
        li    t2, TELA                  # t2 = endereco base de tela
        add   t1, t1, t2                # t1 = &tela[y][x]
        li    t3, 42                    # t3 = 42 = codigo ASCII de '*'
        sb    t3, 0(t1)                 # tela[y][x] = '*'
        ret                             # return

# ---------------------------------------------------------------------------
# int main()
# ---------------------------------------------------------------------------
main:
        addi  sp, sp, -16               # aloca o frame de 16 bytes
        sw    ra, 12(sp)                # salva ra (main chama outras funcoes)
        jal   ra, limpar_tela           # limpar_tela()
        li    a0, 32                    # a0 = x = LARGURA / 2 = 32
        li    a1, 0                     # a1 = y = 0
        li    a2, 32                    # a2 = tamanho = ALTURA = 32
        jal   ra, sierpinski            # sierpinski(32, 0, 32)
        jal   ra, imprimir_tela         # imprimir_tela()
        li    a0, 0                     # return 0  (valor de retorno em a0)
        lw    ra, 12(sp)                # restaura ra
        addi  sp, sp, 16                # libera o frame
        ret                             # retorna ao _start
