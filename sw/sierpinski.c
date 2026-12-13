#include <stdio.h>

#define ALTURA 32
#define LARGURA 64

char tela[ALTURA][LARGURA];

void limpar_tela() {
    for (int i = 0; i < ALTURA; i++) {
        for (int j = 0; j < LARGURA; j++) {
            tela[i][j] = ' ';
        }
    }
}

void imprimir_tela() {
    for (int i = 0; i < ALTURA; i++) {
        for (int j = 0; j < LARGURA; j++) {
            putchar(tela[i][j]);
        }
        putchar('\n');
    }
}

// (x, y) É o vértice superior do triângulo atual
void sierpinski(int x, int y, int tamanho) {
    // Caso base: desenha um ponto quando o triângulo chega ao tamanho mínimo
    if (tamanho == 1) {
        tela[y][x] = '*';
        return;
    } else if (tamanho == 0) {
        return;
    }

    int metade = tamanho / 2;

    // 1. Triângulo do topo
    sierpinski(x, y, metade);
    // 2. Triângulo inferior esquerdo
    sierpinski(x - metade, y + metade, metade);
    // 3. Triângulo inferior direito
    sierpinski(x + metade, y + metade, metade);
}

int main() {
    limpar_tela();
    // Inicia no topo central (x = 32, y = 0) com altura 32 (potência de 2)
    sierpinski(LARGURA / 2, 0, ALTURA);
    imprimir_tela();
    return 0;
}