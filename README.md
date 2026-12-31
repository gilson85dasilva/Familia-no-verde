# Família no Verde

As contas da casa, no verde. App de finanças da família: contas Principal e Reserva,
entradas e saídas, resumo mensal, categorias, metas por categoria e histórico com
busca e filtros. Os dados ficam salvos na conta do usuário e sincronizam entre aparelhos.

Site estático (HTML, CSS e JavaScript) publicado na Vercel:
https://financaspro-ten.vercel.app/

## O que mudou nesta versão (rebrand + Fase 1)

1. **Marca nova** — o app agora se chama **Família no Verde** (tagline "As contas da
   casa, no verde."): título da aba "Família no Verde | Finanças da casa", logo nova
   no carregamento, login e cadastro, ícone novo no topo, favicon e ícone do
   aplicativo (manifest). Login e cadastro com o mesmo visual e rótulos visíveis,
   centralizados na tela. Textos de template e linguagem técnica removidos da
   interface.
2. **Layout sem cortes** — "Resumo mensal" e "Metas por categoria" não cortam mais
   mini-cartões, legenda, seletor de categoria nem o campo da meta, do celular ao
   monitor grande.
3. **Data no fuso local** — o novo lançamento usa a data local (não adianta mais um
   dia à noite) e o agrupamento por mês acompanha o mês local.
4. **Exclusão protegida** — excluir um lançamento pede confirmação mostrando
   descrição e valor; os botões de editar/excluir ficam sempre visíveis, inclusive
   no toque; "Limpar conta" mostra quantos lançamentos serão apagados e exige
   digitar LIMPAR para confirmar.
5. **Esqueci minha senha** — link no login que envia o e-mail de redefinição, com
   mensagem neutra que não revela se o e-mail tem conta.

As regras de cálculo (saldo, resumo, categorias, metas) e a estrutura dos dados
salvos não mudaram: quem já usava o app continua com os mesmos dados.

## Novidade: comparativo mensal

Os gastos agora são separados por mês, com comparativo entre meses — tudo calculado
a partir dos lançamentos já existentes, sem mudar nada nos dados salvos:

1. **Seletor de mês** no "Resumo mensal" — setas para mês anterior/próximo e botão
   "Hoje" para voltar ao mês atual. Resumo, categorias do mês, metas e os totais de
   Entradas/Saídas do topo acompanham o mês selecionado (o saldo continua sendo o
   saldo geral da conta), sempre com o mês indicado na tela.
2. **Comparativo com o mês anterior** — nova seção "Comparativo mensal" com receitas,
   despesas e saldo do mês selecionado contra o mês anterior: variação em R$ e em %,
   com seta e cor (verde = melhorou, vermelho = piorou; nas despesas, gastar menos
   é verde).
3. **Despesas por categoria** — para cada categoria, gasto do mês contra o mês
   anterior, com variação em R$ e % (categoria nova aparece como "novo"), ordenado
   pelas maiores mudanças.
4. **Últimos 6 meses** — gráfico de barras de receitas × despesas dos últimos 6
   meses até o mês selecionado; tocar em um mês abre o resumo dele.

Tudo respeita a conta selecionada (Principal ou Reserva). Meses sem lançamentos
mostram um aviso claro, sem quebrar a tela. A lógica de agregação fica em
`js/monthly-logic.js`, separada da interface.

## Como publicar

1. Copie **o conteúdo** desta pasta para a raiz do repositório (substituindo
   `index.html`, `css/`, `js/`, `assets/`, `manifest.webmanifest`, `vercel.json` e
   `netlify.toml`).
2. Faça commit e push para a branch `main`.
3. A Vercel publica automaticamente a nova versão no mesmo endereço.

Não apague o `js/firebase-config.js` do repositório ao substituir os arquivos se
ele tiver sido ajustado depois — ele guarda a configuração de acesso do app.
