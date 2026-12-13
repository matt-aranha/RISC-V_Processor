# Processador RISC-V RV32I: ciclo único

Implementação em Verilog RTL do conjunto base **RV32I** (37 instruções) em microarquitetura de **ciclo único**. Projeto final da disciplina Arquitetura de Computadores (DCOMP0415), desenvolvido sob orientação do **Professor Dr. Calebe Micael de Oliveira Conceição**. 

## Características

- ISA RV32I, **little-endian**, PC iniciando em `0x00000000` após o reset.
- Memórias de instruções (1 KB) e de dados (4 KB) **separadas**, com leitura assíncrona.
- E/S mapeada em memória: saída de caractere e parada (ver [Mapa de memória](#mapa-de-memória)).
- Acesso a byte, meia-palavra e palavra (`lb`, `lbu`, `lh`, `lhu`, `lw`, `sb`, `sh`, `sw`).
- Verilog-2001, simulado com Icarus Verilog e inspecionado com GTKWave.

## Estrutura do repositório

```
.
├── rtl/        # Verilog sintetizável
├── tb/         # testbenches (um por módulo + suíte de sistema)
├── sw/         # programas de teste (.hex)
├── scripts/    # files.f (lista de fontes) e gen_tests.py (gerador dos .hex)
├── sim/        # saídas de simulação (.vvp, .vcd), ignoradas pelo git
└── docs/       # imagens e documentação adicional
```

## Arquitetura

```mermaid
flowchart LR
    PCreg["PC (flopr)"] -->|PC| IMEM["imem"]
    IMEM -->|Instr| CTRL["control_unit<br/>maindec + aludec"]
    IMEM -->|"Instr[19:15], [24:20], [11:7]"| RF["regfile"]
    IMEM -->|"Instr[31:7]"| EXT["extend"]
    CTRL -.->|"sinais de controle"| RF
    RF -->|RD1| MUXA{{"srcamux<br/>ALUSrcA"}}
    PCreg -->|PC| MUXA
    RF -->|"RD2 (WriteData)"| MUXB{{"srcbmux<br/>ALUSrcB"}}
    EXT -->|ImmExt| MUXB
    MUXA -->|SrcA| ALU["alu"]
    MUXB -->|SrcB| ALU
    ALU -->|"ALUResult (endereço)"| DMEM["dmem"]
    RF -->|WriteData| DMEM
    DMEM -->|ReadData| MUXR{{"resultmux<br/>ResultSrc"}}
    ALU -->|ALUResult| MUXR
    EXT -->|ImmExt| MUXR
    PCreg --> ADD4["PC + 4"]
    ADD4 -->|PCPlus4| MUXR
    PCreg --> ADDT["PC + ImmExt"]
    EXT -->|ImmExt| ADDT
    ADD4 -->|PCPlus4| MUXP{{"pcmux<br/>PCSrc"}}
    ADDT -->|PCTarget| MUXP
    ALU -->|"ALUResult com bit 0 zerado"| MUXP
    MUXP -->|PCNext| PCreg
    MUXR -->|Result| RF
```

### Módulos (`rtl/`)

| Arquivo | Módulo | Função |
|---|---|---|
| `top.v` | `top` | Liga o núcleo à `imem` e à `dmem`. É a interface exposta ao testbench e, depois, à placa. |
| `riscv_single_cycle.v` | `riscv_single_cycle` | Núcleo: `control_unit` + `datapath`, sem memórias. |
| `control_unit.v` | `control_unit` | Instancia `maindec` e `aludec`; avalia a condição dos desvios e gera `PCSrc`. |
| `maindec.v` | `maindec` | Decodifica o `opcode` nos sinais de controle principais. |
| `aludec.v` | `aludec` | Decodifica `ALUOp`, `funct3` e `funct7[5]` em `ALUControl`. |
| `datapath.v` | `datapath` | PC, somadores, banco de registradores, extensor, ALU e multiplexadores. |
| `datapath_blocks.v` | `flopr`, `adder`, `mux2`, `mux3`, `mux4` | Blocos genéricos parametrizados. |
| `alu.v` | `alu` | 10 operações; gera a flag `Zero`. |
| `regfile.v` | `regfile` | 32 × 32 bits, 2 leituras assíncronas, 1 escrita síncrona; `x0` fixo em zero. |
| `extend.v` | `extend` | Extensão de sinal dos imediatos I, S, B, J e U. |
| `imem.v` | `imem` | ROM de instruções (`DEPTH` palavras, potência de 2) carregada de um `.hex` (`MEM_FILE`); posições não usadas valem NOP. |
| `dmem.v` | `dmem` | RAM de dados (`DEPTH` palavras, potência de 2) com seleção e extensão de byte/meia-palavra conforme `funct3`. |

## Unidade de controle

Sinais por tipo de instrução (`maindec.v`):

| Tipo (opcode) | RegWrite | ImmSrc | ALUSrcA | ALUSrcB | MemWrite | ResultSrc | Branch | Jump | Jalr | ALUOp |
|---|---|---|---|---|---|---|---|---|---|---|
| Load (`0000011`) | 1 | 000 | 0 | 1 | 0 | 01 | 0 | 0 | 0 | 00 |
| Store (`0100011`) | 0 | 001 | 0 | 1 | 1 | 00 | 0 | 0 | 0 | 00 |
| R-type (`0110011`) | 1 | 000 | 0 | 0 | 0 | 00 | 0 | 0 | 0 | 10 |
| Branch (`1100011`) | 0 | 010 | 0 | 0 | 0 | 00 | 1 | 0 | 0 | 01 |
| I-type ALU (`0010011`) | 1 | 000 | 0 | 1 | 0 | 00 | 0 | 0 | 0 | 10 |
| `jal` (`1101111`) | 1 | 011 | 0 | 0 | 0 | 10 | 0 | 1 | 0 | 00 |
| `jalr` (`1100111`) | 1 | 000 | 0 | 1 | 0 | 10 | 0 | 0 | 1 | 00 |
| `lui` (`0110111`) | 1 | 100 | 0 | 0 | 0 | 11 | 0 | 0 | 0 | 00 |
| `auipc` (`0010111`) | 1 | 100 | 1 | 1 | 0 | 00 | 0 | 0 | 0 | 00 |

Codificações:

| Sinal | Valores |
|---|---|
| `ImmSrc` | `000` I, `001` S, `010` B, `011` J, `100` U |
| `ResultSrc` | `00` ALUResult, `01` ReadData, `10` PC+4, `11` ImmExt |
| `PCSrc` | `00` PC+4, `01` PC+ImmExt (desvio tomado ou `jal`), `10` `jalr` |
| `ALUControl` | `0000` add, `0001` sub, `0010` sll, `0011` slt, `0100` sltu, `0101` xor, `0110` srl, `0111` sra, `1000` or, `1001` and |

**Desvios.** `beq` e `bne` usam `sub` e a flag `Zero`. `blt` e `bge` usam `slt`; `bltu` e `bgeu` usam `sltu`. Nesses quatro, o bit 0 do resultado da ALU decide (invertido em `bge` e `bgeu`).

### Mapa de memória

A `imem` e a `dmem` têm espaços de endereçamento independentes, ambos começando em `0x00000000`.

| Endereço | Conteúdo |
|---|---|
| `0x00000000-0x00000FFF` | RAM de dados (4 KB) |
| `0x10000000` | Saída de caractere (`sb`): o testbench imprime o byte (equivale a `putchar`) |
| `0x10000004` | Parada: qualquer escrita encerra a simulação |

O `top.v` decodifica `DataAdr[31:28] == 4'h1` como região de E/S e bloqueia a escrita na RAM nesse caso.

## Decisões de projeto e limitações

- **Escrita do banco na borda de subida.** Com leitura assíncrona, escrever na descida altera `RD1`/`RD2` no meio do ciclo e quebra `jalr` com `rd == rs1`. A escrita na descida só volta a fazer sentido no pipeline.
- **`jalr` zera o bit 0 do alvo**, como pede a especificação.
- **`ecall`, `ebreak` e `fence` não são implementados**: opcodes desconhecidos viram NOP.
- **Acessos desalinhados não geram exceção.** Em `dmem`, a posição é `A[9:2]` e o byte é `A[1:0]`; `sh` com `A[0] = 1` não é tratado.
- **Endereçamento com wrap:** cada memória usa só `log2(DEPTH)` bits de índice de palavra (`A[9:2]` na `imem`, `A[11:2]` na `dmem`), então endereços acima da capacidade repetem o conteúdo.
- **A região de E/S é só de escrita.** Leituras em `0x1xxxxxxx` não são decodificadas.
- **Memórias com leitura assíncrona.** O mapeamento em blocos de RAM da FPGA será tratado na etapa de síntese.

## Como simular

Execute sempre a partir da raiz do repositório (os caminhos de `scripts/files.f` e dos `.hex` são relativos a ela).

```bash
# 1. Gerar os programas de teste
python scripts/gen_tests.py

# 2. Compilar e rodar a suíte de sistema
iverilog -Wall -f scripts/files.f -o sim/rv32i_suite.vvp tb/rv32i_suite_tb.v
vvp sim/rv32i_suite.vvp

# 3. (opcional) Testbench de um módulo, por exemplo a ALU
iverilog -f scripts/files.f -o sim/alu.vvp tb/alu_tb.v
vvp sim/alu.vvp

# 4. Formas de onda
gtkwave sim/rv32i_full_suite.vcd
```

Resultado esperado da suíte de sistema: três linhas `[OK]` e `=== TODAS AS SUITES PASSARAM ... ===`.

## Verificação

### Testbenches unitários (`tb/`)

| Testbench | Verifica |
|---|---|
| `alu_tb.v` | As 10 operações da ALU e a flag `Zero` |
| `extend_tb.v` | Imediatos I, S, B, J e U, inclusive negativos |
| `regfile_tb.v` | Escrita/leitura, leitura dupla, `WE3 = 0` e `x0` imutável |
| `control_unit_tb.v` | Sinais de controle por opcode |
| `mem_tb.v` | `imem` e `dmem` (byte, meia-palavra, palavra); requer `sw/program.hex` |
| `top_tb.v` | Processador completo executando `sw/program.hex` |
| `sierpinski_tb.v` | Programa recursivo final (`sw/sierpinski.hex`): imprime a saída e conta instruções |

### Suíte de sistema (`tb/rv32i_suite_tb.v`)

Três programas, gerados por `scripts/gen_tests.py` e executados em paralelo, cada um em seu próprio `top`. O programa se autoverifica e sinaliza o resultado por uma escrita na `dmem`:

- **Sucesso:** `sw 0x777` no endereço `0xFC`.
- **Falha:** `sw x30` no endereço `0xF8`, onde `x30` é o número do sub-teste que falhou.

| Suíte | Arquivo | Cobre |
|---|---|---|
| 1 | `sw/test_rv32i_alu_mem.hex` | `lui`, `auipc`, `addi`, `slli`, `srli`, `srai`, `slti`, `sltiu`, `add`, `and`, `or`, `xor`, `sra`, `sw`, `lw`, `lb`, `lbu`, `lh`, `lhu`, `sb`, `sh` |
| 2 | `sw/test_rv32i_ctrl.hex` | `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` (tomados e não tomados), `jal`, `jalr` |
| 3 | `sw/test_rv32i_jalr.hex` | `jalr` com `rd == rs1` e limpeza do bit 0 do alvo |

**Cobertura atual: 29 das 37 instruções.** Ainda sem programa de teste: `sub`, `sll`, `srl`, `slt`, `sltu` (formas registrador-registrador), `xori`, `ori` e `andi`. A ALU já é testada isoladamente, mas o caminho de decodificação dessas instruções ainda não passa por um teste de sistema.

## Programa recursivo - Fractal de Sierpinski

`sw/sierpinski.c` (original) e `sw/sierpinski.asm` (tradução manual para RV32I, comentada linha a linha) desenham um triângulo de Sierpinski de 32 × 64 caracteres. O `.hex` é gerado com `riscv64-unknown-elf-as -march=rv32i -mabi=ilp32` e `ld -Ttext 0`.

```bash
iverilog -Wall -f scripts/files.f -o sim/sierpinski.vvp tb/sierpinski_tb.v
vvp sim/sierpinski.vvp
```

A saída (também gravada em `sim/sierpinski_out.txt`) é idêntica byte a byte à do programa C compilado no PC. Execução: 49.403 instruções (= ciclos, em ciclo único).


## Referências

- **HARRIS, S.; HARRIS, D.** *Digital Design and Computer Architecture, RISC-V Edition*. Processador de ciclo único: Cap. 7.3, Fig. 7.12 (p. 407), Tabelas 7.2 e 7.3 (pp. 408-409), Fig. 7.16 com `jal` (p. 413). Formatos e imediatos: Fig. 6.26 (p. 340). Referência do RV32I: Apêndice B, Tabela B.1 (p. 544).
- **PATTERSON, D.; HENNESSY, J.** *Computer Organization and Design, RISC-V Edition*. Cap. 4 (O processador) e Reference Data Card.

## Próximos passos

- Fechar a cobertura das 37 instruções na suíte de sistema.
- Pipeline de 5 estágios (IF, ID, EX, MEM, WB) com forwarding, stall de load-use e flush de desvios.
- Síntese e validação física na FPGA Altera DE2 (Cyclone II EP2C35F672C6).