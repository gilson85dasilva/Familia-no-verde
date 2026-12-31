// Lógica pura de agregação e comparativo mensal do Família no Verde.
// Sem dependência de DOM/Firebase: recebe os lançamentos existentes
// (date "AAAA-MM-DD", type "income"|"expense", category, amount)
// e calcula totais por mês, variações e série dos últimos meses.

export function shiftMonth(monthValue, delta) {
    const [year, month] = String(monthValue).split("-").map(Number);
    const date = new Date(year, month - 1 + delta, 1);
    const shiftedYear = date.getFullYear();
    const shiftedMonth = String(date.getMonth() + 1).padStart(2, "0");
    return `${shiftedYear}-${shiftedMonth}`;
}

export function summarizeMonth(transactions, monthValue) {
    const summary = {
        month: monthValue,
        income: 0,
        expense: 0,
        net: 0,
        count: 0,
        expenseByCategory: {}
    };

    (transactions || []).forEach((transaction) => {
        if (!transaction || typeof transaction.date !== "string") return;
        if (!transaction.date.startsWith(monthValue)) return;
        const amount = Number(transaction.amount || 0);
        if (!Number.isFinite(amount) || amount <= 0) return;

        summary.count += 1;
        if (transaction.type === "income") {
            summary.income += amount;
        } else {
            summary.expense += amount;
            const category = transaction.category || "outros";
            summary.expenseByCategory[category] = (summary.expenseByCategory[category] || 0) + amount;
        }
    });

    summary.net = summary.income - summary.expense;
    return summary;
}

// Variação entre dois valores. pct é null quando o mês anterior é zero
// e o atual é positivo (categoria/métrica nova) — evita divisão por zero.
export function computeVariation(current, previous) {
    const delta = current - previous;
    let pct;
    if (previous === 0) {
        pct = current === 0 ? 0 : null;
    } else {
        pct = (delta / Math.abs(previous)) * 100;
    }
    return { current, previous, delta, pct };
}

export function compareMonths(transactions, monthValue) {
    const previousMonth = shiftMonth(monthValue, -1);
    const current = summarizeMonth(transactions, monthValue);
    const previous = summarizeMonth(transactions, previousMonth);

    return {
        month: monthValue,
        previousMonth,
        current,
        previous,
        income: computeVariation(current.income, previous.income),
        expense: computeVariation(current.expense, previous.expense),
        net: computeVariation(current.net, previous.net)
    };
}

// Comparativo de despesas por categoria: união das categorias com gasto
// em qualquer um dos dois meses, ordenado pela maior variação absoluta
// (desempate pelo maior gasto atual).
export function categoryComparison(transactions, monthValue) {
    const previousMonth = shiftMonth(monthValue, -1);
    const current = summarizeMonth(transactions, monthValue);
    const previous = summarizeMonth(transactions, previousMonth);

    const categories = new Set([
        ...Object.keys(current.expenseByCategory),
        ...Object.keys(previous.expenseByCategory)
    ]);

    return [...categories]
        .map((category) => ({
            category,
            ...computeVariation(
                current.expenseByCategory[category] || 0,
                previous.expenseByCategory[category] || 0
            )
        }))
        .sort((a, b) => Math.abs(b.delta) - Math.abs(a.delta) || b.current - a.current);
}

// Série dos últimos `count` meses terminando no mês selecionado (inclusive).
export function lastMonthsSeries(transactions, monthValue, count = 6) {
    const series = [];
    for (let offset = count - 1; offset >= 0; offset -= 1) {
        series.push(summarizeMonth(transactions, shiftMonth(monthValue, -offset)));
    }
    return series;
}
