# Blokito

Jogo de blocos arcade desenvolvido em **Flutter + Flame**.

## Como rodar

Este projeto contém os arquivos `lib/` e `pubspec.yaml` do jogo. Para
rodá-lo, é preciso criar um projeto Flutter padrão e copiar esses
arquivos por cima.

### Passo a passo

1. Crie um projeto Flutter novo:
   ```bash
   flutter create blokito
   cd blokito
   ```

2. Substitua o `pubspec.yaml` e a pasta `lib/` pelos que vieram neste
   pacote (sobrescrevendo o conteúdo gerado pelo `flutter create`).

3. Instale as dependências:
   ```bash
   flutter pub get
   ```

4. Rode o jogo:
   ```bash
   # Para desktop (recomendado para usar teclado):
   flutter run -d windows   # ou macos / linux

   # Para Chrome:
   flutter run -d chrome

   # Para Android:
   flutter run -d android
   ```

## Controles

### Teclado
- `←` / `A` — Mover peça para a esquerda
- `→` / `D` — Mover peça para a direita
- `↓` / `S` — Soft drop (queda acelerada)
- `↑` / `W` — Rotacionar peça
- `Espaço` — Hard drop (peça cai instantaneamente)
- `R` — Reiniciar após o Game Over

### Touch (botões na tela, embaixo)
- Setas de movimento, botão GIRAR e botões de drop.

## Estrutura do código

```
lib/
├── main.dart                       # Entry point: MaterialApp + GameWidget
├── game/
│   ├── blokito_game.dart           # FlameGame principal (loop, render, controles)
│   ├── playfield.dart              # Tabuleiro 10x20 + colisão + clear de linhas
│   ├── piece.dart                  # Peça ativa (posição, rotação)
│   └── tetromino.dart              # As 7 peças clássicas e suas rotações
├── overlays/
│   └── game_over_overlay.dart      # Tela de Game Over
└── widgets/
    └── touch_controls.dart         # Botões de controle para celular
```
