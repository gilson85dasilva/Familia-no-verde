# Guia de Instalação e Execução - Finanças Pro Flutter

## Pré-requisitos

Antes de começar, certifique-se de ter instalado:

1. **Flutter SDK** (versão 3.0.0 ou superior)
   - Download: https://flutter.dev/docs/get-started/install
   - Siga as instruções para seu sistema operacional

2. **Android Studio** (para desenvolvimento Android)
   - Download: https://developer.android.com/studio
   - Instale o Android SDK e configure um emulador

3. **Xcode** (para desenvolvimento iOS - apenas macOS)
   - Disponível na App Store
   - Instale os Command Line Tools

## Passos para Executar

### 1. Verificar Instalação do Flutter

Abra o terminal e execute:

```bash
flutter doctor
```

Certifique-se de que todos os itens estão marcados com ✓ (check).

### 2. Navegar até o Diretório do Projeto

```bash
cd "c:\Users\klg\Desktop\finançasPro\flutter_app"
```

### 3. Instalar Dependências

Execute o comando para baixar todas as dependências do projeto:

```bash
flutter pub get
```

### 4. Verificar Dispositivos Disponíveis

Para ver os dispositivos/emuladores disponíveis:

```bash
flutter devices
```

### 5. Executar o Aplicativo

#### Opção A: Usando um Emulador Android

1. Abra o Android Studio
2. Abra o AVD Manager (Android Virtual Device Manager)
3. Inicie um emulador
4. No terminal, execute:

```bash
flutter run
```

#### Opção B: Usando um Dispositivo Físico

1. Ative o modo desenvolvedor no seu dispositivo Android/iOS
2. Conecte o dispositivo ao computador via USB
3. Autorize a depuração USB
4. Execute:

```bash
flutter run
```

#### Opção C: Modo Debug no Chrome (Web)

```bash
flutter run -d chrome
```

### 6. Hot Reload

Enquanto o app estiver rodando, você pode fazer alterações no código e pressionar:
- `r` no terminal para hot reload
- `R` para hot restart
- `q` para sair

## Compilar para Produção

### Android (APK)

```bash
flutter build apk --release
```

O arquivo APK estará em: `build/app/outputs/flutter-apk/app-release.apk`

### Android (App Bundle para Google Play)

```bash
flutter build appbundle --release
```

### iOS

```bash
flutter build ios --release
```

## Solução de Problemas Comuns

### Erro: "Flutter SDK not found"
- Adicione o Flutter ao PATH do sistema
- Reinicie o terminal/IDE

### Erro: "No devices found"
- Certifique-se de que um emulador está rodando
- Ou conecte um dispositivo físico com depuração USB ativada

### Erro: "Gradle build failed" (Android)
- Limpe o cache: `flutter clean`
- Reinstale dependências: `flutter pub get`
- Tente novamente: `flutter run`

### Erro: Firebase
- Verifique as credenciais em `lib/services/firebase_config.dart`
- O app funciona em modo offline mesmo sem Firebase configurado

## Estrutura de Pastas Importante

```
flutter_app/
├── lib/              # Código fonte Dart
├── android/          # Configurações Android (será criado no primeiro build)
├── ios/              # Configurações iOS (será criado no primeiro build)
├── test/             # Testes unitários
├── pubspec.yaml      # Dependências do projeto
└── README.md         # Documentação
```

## Próximos Passos

1. Personalize as cores em `lib/utils/app_theme.dart`
2. Configure Firebase seguindo o README.md
3. Teste todas as funcionalidades
4. Compile para produção quando estiver pronto

## Suporte

Para mais informações sobre Flutter:
- Documentação oficial: https://flutter.dev/docs
- Cookbook: https://flutter.dev/docs/cookbook
- API Reference: https://api.flutter.dev/

Bom desenvolvimento!
