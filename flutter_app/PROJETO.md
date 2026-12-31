# Finanças Pro - Aplicação Mobile Flutter

## Resumo do Projeto

Aplicação mobile completa de gerenciamento financeiro pessoal desenvolvida em Flutter, baseada na versão web original.

## ✨ Funcionalidades Implementadas

### Autenticação
- ✅ Tela de registro com validação
- ✅ Tela de login
- ✅ Integração com Firebase Authentication
- ✅ Modo offline (funciona sem Firebase)

### Gerenciamento Financeiro
- ✅ Dashboard com resumo financeiro
- ✅ Duas contas (Principal e Reserva)
- ✅ Cadastro de receitas e despesas
- ✅ Categorias customizadas
- ✅ Filtros por data, categoria e tipo
- ✅ Edição e exclusão de transações

### Visualização de Dados
- ✅ Gráfico de pizza (receitas vs despesas)
- ✅ Gráficos de barras por categoria
- ✅ Indicadores visuais de saldo
- ✅ Resumo mensal

### Metas Financeiras
- ✅ Definição de metas por categoria
- ✅ Acompanhamento de progresso
- ✅ Alertas de meta excedida

### Sincronização
- ✅ Armazenamento local (SharedPreferences)
- ✅ Sincronização em nuvem (Firestore)
- ✅ Persistência de dados offline

## 📱 Estrutura da Aplicação

### Models (Modelos de Dados)
- `transaction_model.dart` - Modelo de transação financeira
- `account_model.dart` - Modelo de conta com cálculos
- `app_state_model.dart` - Estado global da aplicação

### Services (Serviços)
- `firebase_config.dart` - Configurações do Firebase
- `firebase_service.dart` - Operações de autenticação e banco
- `local_storage_service.dart` - Armazenamento local

### Screens (Telas)
- `boot_screen.dart` - Tela de carregamento inicial
- `register_screen.dart` - Registro de novos usuários
- `login_screen.dart` - Login de usuários
- `main_app_screen.dart` - Dashboard principal

### Widgets (Componentes Reutilizáveis)
- `glass_card.dart` - Card com efeito de vidro
- `hero_panel.dart` - Painel hero com gradiente
- `transaction_item.dart` - Item de transação

### Utils (Utilitários)
- `app_theme.dart` - Tema e cores da aplicação
- `format_helper.dart` - Formatação de valores e datas

## 🎨 Design

A aplicação segue fielmente o design da versão web, com:
- Paleta de cores verde-água e bege
- Efeitos de vidro (glass morphism)
- Gradientes suaves
- Sombras e elevações
- Animações fluidas
- Interface responsiva

## 🔧 Tecnologias Utilizadas

- **Flutter** 3.0+ - Framework mobile
- **Dart** 3.0+ - Linguagem de programação
- **Firebase Auth** - Autenticação
- **Cloud Firestore** - Banco de dados
- **SharedPreferences** - Armazenamento local
- **Provider** - Gerenciamento de estado
- **FL Chart** - Gráficos e visualizações
- **Intl** - Formatação de datas/moedas

## 📦 Dependências Principais

```yaml
dependencies:
  flutter: sdk
  firebase_core: ^2.24.2
  firebase_auth: ^4.16.0
  cloud_firestore: ^4.14.0
  shared_preferences: ^2.2.2
  intl: ^0.18.1
  provider: ^6.1.1
  fl_chart: ^0.66.0
  google_fonts: ^6.1.0
```

## 🚀 Como Executar

1. Instale o Flutter SDK
2. Clone o repositório
3. Navegue até `flutter_app/`
4. Execute `flutter pub get`
5. Execute `flutter run`

Veja `INSTALL.md` para instruções detalhadas.

## 📱 Plataformas Suportadas

- ✅ Android (API 21+)
- ✅ iOS (13.0+)
- ✅ Web
- ✅ Windows
- ✅ macOS
- ✅ Linux

## 🔐 Configuração do Firebase

Edite `lib/services/firebase_config.dart` com suas credenciais:

```dart
static const String apiKey = "SUA_API_KEY";
static const String authDomain = "SEU_AUTH_DOMAIN";
static const String projectId = "SEU_PROJECT_ID";
// ...
```

## 📊 Fluxo da Aplicação

```
Boot Screen (2s)
    ↓
Firebase OK? → Sim → Usuário logado? → Sim → Dashboard
             ↓                        ↓
             Não                     Não
             ↓                        ↓
       Registro/Login          Tela de Login
             ↓                        ↓
         Dashboard ← ← ← ← ← ← ← ← ← ←
```

## 🎯 Funcionalidades Futuras (Sugestões)

- [ ] Modo escuro
- [ ] Backup/restauração manual
- [ ] Exportação para Excel/PDF
- [ ] Notificações push
- [ ] Biometria
- [ ] Múltiplas moedas
- [ ] Compartilhamento de contas
- [ ] Categorias personalizadas

## 📝 Notas Importantes

1. A aplicação funciona offline e sincroniza quando conectada
2. Firebase é opcional - o app funciona localmente sem ele
3. Todos os dados são criptografados no Firebase
4. Formato de data: DD/MM/YYYY (padrão brasileiro)
5. Moeda: Real (R$)

## 🏗️ Arquitetura

```
Presentation Layer (UI)
    ↓
Business Logic Layer (Services)
    ↓
Data Layer (Models + Storage)
```

## 👨‍💻 Desenvolvimento

A aplicação foi desenvolvida seguindo boas práticas:
- Clean Architecture
- Separação de responsabilidades
- Widgets reutilizáveis
- Código documentado
- Tratamento de erros
- Estado imutável

## 📄 Licença

Baseado na versão web do Finanças Pro.

---

**Desenvolvido com Flutter** 💙
