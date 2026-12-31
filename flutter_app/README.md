# Finanças Pro - Flutter App

Aplicação mobile de gerenciamento financeiro pessoal desenvolvida em Flutter.

## Funcionalidades

- Autenticação com Firebase (email/senha)
- Gerenciamento de contas (Principal e Reserva)
- Registro de receitas e despesas
- Categorização de transações
- Metas financeiras por categoria
- Gráficos e relatórios mensais
- Sincronização em nuvem com Firestore
- Armazenamento local com SharedPreferences
- Interface moderna e responsiva

## Requisitos

- Flutter SDK 3.0.0 ou superior
- Dart 3.0.0 ou superior
- Android Studio / Xcode (para compilação Android/iOS)

## Instalação

1. Clone o repositório
2. Navegue até o diretório do projeto:
   ```bash
   cd flutter_app
   ```

3. Instale as dependências:
   ```bash
   flutter pub get
   ```

4. Configure o Firebase:
   - Edite o arquivo `lib/services/firebase_config.dart` com suas credenciais do Firebase
   - Ou utilize o modo offline (dados salvos apenas localmente)

5. Execute o app:
   ```bash
   flutter run
   ```

## Estrutura do Projeto

```
lib/
├── main.dart                 # Arquivo principal
├── models/                   # Modelos de dados
│   ├── transaction_model.dart
│   ├── account_model.dart
│   └── app_state_model.dart
├── screens/                  # Telas da aplicação
│   ├── boot_screen.dart
│   ├── register_screen.dart
│   ├── login_screen.dart
│   └── main_app_screen.dart
├── services/                 # Serviços (Firebase, Storage)
│   ├── firebase_config.dart
│   ├── firebase_service.dart
│   └── local_storage_service.dart
├── utils/                    # Utilitários
│   ├── app_theme.dart
│   └── format_helper.dart
└── widgets/                  # Widgets reutilizáveis
    ├── glass_card.dart
    ├── transaction_item.dart
    └── hero_panel.dart
```

## Configuração do Firebase

Para habilitar a sincronização em nuvem, configure o Firebase:

1. Crie um projeto no [Firebase Console](https://console.firebase.google.com)
2. Ative o Firebase Authentication (Email/Password)
3. Crie um banco Firestore
4. Copie as credenciais para `lib/services/firebase_config.dart`

## Build para Produção

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

## Licença

Este projeto é baseado na versão web do Finanças Pro.
