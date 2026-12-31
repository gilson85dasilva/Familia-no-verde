import { initializeApp } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-app.js";
import {
    createUserWithEmailAndPassword,
    getAuth,
    onAuthStateChanged,
    sendPasswordResetEmail,
    signInWithEmailAndPassword,
    signOut
} from "https://www.gstatic.com/firebasejs/11.6.1/firebase-auth.js";
import { getFirestore, doc, getDoc, onSnapshot, setDoc } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-firestore.js";
import { hasLocalFirebaseConfig, localFirebaseConfig } from "./firebase-config.js";
import { shiftMonth, summarizeMonth, compareMonths, categoryComparison, lastMonthsSeries } from "./monthly-logic.js";

const STORAGE_KEY = "financas-pro-local-state";
const injectedFirebaseConfig = typeof globalThis.__firebase_config !== "undefined" ? JSON.parse(globalThis.__firebase_config) : null;
const firebaseConfig = injectedFirebaseConfig || (hasLocalFirebaseConfig() ? localFirebaseConfig : null);
const firebaseEnabled = Boolean(firebaseConfig);
const app = firebaseEnabled ? initializeApp(firebaseConfig) : null;
const auth = firebaseEnabled ? getAuth(app) : null;
const db = firebaseEnabled ? getFirestore(app) : null;
const appId = typeof globalThis.__app_id !== "undefined" ? globalThis.__app_id : "financas-pro-v3";

let unsubscribeSync = null;

const defaultState = {
    userName: "Usuário",
    userEmail: "",
    goals: {
        alimentacao: 0,
        moradia: 0,
        transporte: 0,
        lazer: 0,
        saude: 0,
        educacao: 0,
        outros: 0
    },
    accounts: {
        conta1: { name: "Principal", transactions: [] },
        conta2: { name: "Reserva", transactions: [] }
    }
};

window.appState = {
    isLoggedIn: false,
    activeAccountId: "conta1",
    selectedMonth: null, // "AAAA-MM"; null = mês atual (definido no primeiro uso)
    data: structuredClone(defaultState)
};

function getCurrentMonthValue() {
    return getTodayInputValue().slice(0, 7);
}

function getSelectedMonth() {
    if (!window.appState.selectedMonth) {
        window.appState.selectedMonth = getCurrentMonthValue();
    }
    return window.appState.selectedMonth;
}

function setSelectedMonth(monthValue) {
    window.appState.selectedMonth = monthValue;
    updateUIFromState();
}

function cloneDefaultState() {
    return structuredClone(defaultState);
}

function getStorageKey() {
    const userId = auth?.currentUser?.uid || "guest";
    return `${STORAGE_KEY}-${userId}`;
}

function getCategoryLabel(category) {
    const labels = {
        salario: "Salário",
        freelance: "Freelance",
        investimento: "Investimento",
        alimentacao: "Alimentação",
        moradia: "Moradia",
        transporte: "Transporte",
        lazer: "Lazer",
        saude: "Saúde",
        educacao: "Educação",
        outros: "Outros"
    };

    return labels[category] || "Outros";
}

function getMonthLabel(monthValue) {
    const reference = monthValue || getTodayInputValue().slice(0, 7);
    const [year, month] = reference.split("-");
    const date = new Date(Number(year), Number(month) - 1, 1);
    return date.toLocaleDateString("pt-BR", { month: "long", year: "numeric" });
}

function getMonthlyTransactions(transactions) {
    const monthValue = getSelectedMonth();
    return transactions.filter((transaction) => transaction.date.startsWith(monthValue));
}

function getTodayInputValue() {
    const now = new Date();
    const year = now.getFullYear();
    const month = String(now.getMonth() + 1).padStart(2, "0");
    const day = String(now.getDate()).padStart(2, "0");
    return `${year}-${month}-${day}`;
}

function toInputDateValue(value) {
    if (!value) return getTodayInputValue();
    const isoDateMatch = /^\d{4}-\d{2}-\d{2}$/.test(value);
    if (isoDateMatch) return value;

    const brMatch = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(value);
    if (brMatch) {
        const [, day, month, year] = brMatch;
        return `${year}-${month}-${day}`;
    }

    return getTodayInputValue();
}

function formatDisplayDate(value) {
    const normalized = toInputDateValue(value);
    const [year, month, day] = normalized.split("-");
    return `${day}/${month}/${year}`;
}

function normalizeTransactions(transactions) {
    if (!Array.isArray(transactions)) return [];

    return transactions
        .map((transaction) => ({
            id: transaction.id || Date.now() + Math.floor(Math.random() * 1000),
            desc: transaction.desc || "Sem descrição",
            amount: Number(transaction.amount || 0),
            type: transaction.type === "income" ? "income" : "expense",
            category: transaction.category || "outros",
            date: toInputDateValue(transaction.date)
        }))
        .filter((transaction) => Number.isFinite(transaction.amount) && transaction.amount > 0);
}

function normalizeDataShape(data) {
    const source = data && typeof data === "object" ? data : {};
    const normalized = cloneDefaultState();

    normalized.userName = source.userName || defaultState.userName;
    normalized.userEmail = source.userEmail || defaultState.userEmail;
    normalized.goals = {
        ...defaultState.goals,
        ...(source.goals && typeof source.goals === "object" ? source.goals : {})
    };
    normalized.accounts.conta1 = {
        name: source.accounts?.conta1?.name || defaultState.accounts.conta1.name,
        transactions: normalizeTransactions(source.accounts?.conta1?.transactions)
    };
    normalized.accounts.conta2 = {
        name: source.accounts?.conta2?.name || defaultState.accounts.conta2.name,
        transactions: normalizeTransactions(source.accounts?.conta2?.transactions)
    };

    return normalized;
}

function getUserDocRef() {
    if (!firebaseEnabled || !auth?.currentUser) return null;
    return doc(db, "artifacts", appId, "users", auth.currentUser.uid, "profile", "data");
}

function updateStorageModeBadge() {
    const badge = document.getElementById("storageModeBadge");
    if (!badge) return;
    badge.innerText = firebaseEnabled ? "Dados sincronizados" : "Acesso indisponível";
}

function clearSensitiveInputs() {
    ["loginEmail", "loginPassword", "registerName", "registerEmail", "registerPassword"].forEach((id) => {
        const field = document.getElementById(id);
        if (field) field.value = "";
    });
}

function showToast(message) {
    const toast = document.getElementById("toast");
    const toastMsg = document.getElementById("toastMsg");
    if (!toast || !toastMsg) return;
    toastMsg.innerText = message;
    toast.classList.add("show");
    clearTimeout(showToast.timeoutId);
    showToast.timeoutId = setTimeout(() => toast.classList.remove("show"), 3000);
}

function setFormMode(isEditing) {
    const submitButton = document.getElementById("submitButton");
    const cancelButton = document.getElementById("cancelEditButton");

    if (submitButton) {
        submitButton.textContent = isEditing ? "Salvar alterações" : "Registrar";
    }

    if (cancelButton) {
        cancelButton.classList.toggle("hidden", !isEditing);
    }
}

function resetTransactionForm() {
    const financeForm = document.getElementById("financeForm");
    financeForm?.reset();
    const editingField = document.getElementById("editingTransactionId");
    const transactionDate = document.getElementById("transactionDate");

    if (editingField) editingField.value = "";
    if (transactionDate) transactionDate.value = getTodayInputValue();
    setFormMode(false);
}

function refreshIcons() {
    if (window.lucide) {
        lucide.createIcons();
    }
}

function showScreen(id) {
    document.querySelectorAll(".screen").forEach((screen) => screen.classList.add("hidden"));
    document.getElementById(id)?.classList.remove("hidden");
    refreshIcons();
}

async function saveToLocal() {
    localStorage.setItem(getStorageKey(), JSON.stringify(window.appState.data));
}

async function saveToCloud() {
    await saveToLocal();
    if (!firebaseEnabled) return;

    const userDoc = getUserDocRef();
    if (!userDoc || !auth?.currentUser) return;
    await setDoc(userDoc, window.appState.data);
}

window.saveToCloud = saveToCloud;

async function loadFromLocal() {
    const raw = localStorage.getItem(getStorageKey());
    if (!raw) return false;

    try {
        window.appState.data = normalizeDataShape(JSON.parse(raw));
        return true;
    } catch (error) {
        console.error("Erro ao ler dados locais:", error);
        return false;
    }
}

async function applyRemoteData(data) {
    window.appState.data = normalizeDataShape(data);
    await saveToLocal();
}

function setAuthNotice(message) {
    document.querySelectorAll("[data-auth-notice]").forEach((element) => {
        element.textContent = message;
    });
}

function getFirebaseErrorMessage(error) {
    const code = error?.code || "";

    switch (code) {
    case "auth/email-already-in-use":
        return "Esse email já está em uso.";
    case "auth/invalid-email":
        return "O email informado é inválido.";
    case "auth/weak-password":
        return "A senha é fraca. Use pelo menos 6 caracteres.";
    case "auth/invalid-credential":
        return "Email ou senha inválidos.";
    case "auth/user-not-found":
        return "Conta não encontrada para esse email.";
    case "auth/wrong-password":
        return "Senha incorreta.";
    case "auth/network-request-failed":
        return "Falha de rede. Verifique sua conexão.";
    case "permission-denied":
        return "Não foi possível acessar seus dados agora. Tente novamente em instantes.";
    case "unavailable":
        return "O serviço está indisponível no momento. Tente novamente em instantes.";
    default:
        return "Ocorreu um erro inesperado. Tente novamente.";
    }
}

async function startOfflineMode() {
    await loadFromLocal();
    updateStorageModeBadge();
    setAuthNotice("O acesso está indisponível no momento. Tente novamente mais tarde.");
    showScreen("register-screen");
}

async function bootstrapUserData() {
    const userDoc = getUserDocRef();
    if (!userDoc) return;

    const snapshot = await getDoc(userDoc);
    if (snapshot.exists()) {
        await applyRemoteData(snapshot.data());
        return;
    }

    const fallbackName = auth.currentUser?.email?.split("@")[0] || "Usuário";
    window.appState.data = {
        ...cloneDefaultState(),
        userName: fallbackName,
        userEmail: auth.currentUser?.email || ""
    };
    await saveToCloud();
}

function syncData() {
    if (unsubscribeSync) {
        unsubscribeSync();
        unsubscribeSync = null;
    }

    if (!firebaseEnabled) {
        updateUIFromState();
        return;
    }

    const userDoc = getUserDocRef();
    if (!userDoc) return;

    unsubscribeSync = onSnapshot(
        userDoc,
        async (snapshot) => {
            if (!snapshot.exists() || !window.appState.isLoggedIn) return;
            await applyRemoteData(snapshot.data());
            updateUIFromState();
        },
        (error) => console.error("Erro no sync:", error)
    );
}

async function enterApp() {
    window.appState.isLoggedIn = true;
    clearSensitiveInputs();
    updateStorageModeBadge();
    showScreen("main-app");
    updateUIFromState();
    syncData();
}

window.showLoginScreen = () => {
    clearSensitiveInputs();
    setAuthNotice("Entre com seu email e senha.");
    showScreen("login-screen");
};

window.showRegisterScreen = () => {
    clearSensitiveInputs();
    setAuthNotice("Crie sua conta para acessar seu painel financeiro.");
    showScreen("register-screen");
};

window.handleRegister = async () => {
    if (!firebaseEnabled) {
        showToast("O acesso está indisponível no momento. Tente novamente mais tarde.");
        return;
    }

    const name = document.getElementById("registerName")?.value.trim() || "";
    const email = document.getElementById("registerEmail")?.value.trim() || "";
    const password = document.getElementById("registerPassword")?.value.trim() || "";

    if (!name || !email || !password) {
        showToast("Preencha nome, email e senha.");
        return;
    }

    if (password.length < 6) {
        showToast("A senha precisa ter pelo menos 6 caracteres.");
        return;
    }

    try {
        const credential = await createUserWithEmailAndPassword(auth, email, password);
        window.appState.data = {
            ...cloneDefaultState(),
            userName: name,
            userEmail: credential.user.email || email
        };
        try {
            await saveToCloud();
        } catch (saveError) {
            console.error("Conta criada, mas falhou ao salvar perfil:", saveError);
            showToast(`Conta criada, mas o perfil não foi salvo. ${getFirebaseErrorMessage(saveError)}`);
            await enterApp();
            return;
        }
        await enterApp();
    } catch (error) {
        console.error("Erro ao criar conta:", error);
        showToast(getFirebaseErrorMessage(error));
    }
};

window.handleLogin = async () => {
    if (!firebaseEnabled) {
        showToast("O acesso está indisponível no momento. Tente novamente mais tarde.");
        return;
    }

    const email = document.getElementById("loginEmail")?.value.trim() || "";
    const password = document.getElementById("loginPassword")?.value.trim() || "";

    if (!email || !password) {
        showToast("Digite email e senha para entrar.");
        return;
    }

    try {
        await signInWithEmailAndPassword(auth, email, password);
    } catch (error) {
        console.error("Erro no login:", error);
        showToast(getFirebaseErrorMessage(error));
    }
};

window.handleForgotPassword = async () => {
    const email = document.getElementById("loginEmail")?.value.trim() || "";
    const neutralMessage = "Se o email estiver cadastrado, você receberá um link para redefinir a senha.";

    if (!email) {
        showToast("Digite seu email no campo acima para recuperar a senha.");
        document.getElementById("loginEmail")?.focus();
        return;
    }

    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        showToast("O email informado é inválido. Confira e tente de novo.");
        document.getElementById("loginEmail")?.focus();
        return;
    }

    if (!firebaseEnabled) {
        showToast("O acesso está indisponível no momento. Tente novamente mais tarde.");
        return;
    }

    try {
        await sendPasswordResetEmail(auth, email);
    } catch (error) {
        console.error("Erro ao pedir redefinição de senha:", error);
        if (error?.code === "auth/invalid-email") {
            showToast("O email informado é inválido. Confira e tente de novo.");
            return;
        }
        // Mensagem neutra também em erro: não revela se o email tem conta.
    }
    showToast(neutralMessage);
};

window.handleLogout = async () => {
    window.appState.isLoggedIn = false;
    clearSensitiveInputs();
    if (unsubscribeSync) {
        unsubscribeSync();
        unsubscribeSync = null;
    }

    if (firebaseEnabled && auth?.currentUser) {
        await signOut(auth);
    }

    showScreen("login-screen");
};

window.switchAccount = (id) => {
    window.appState.activeAccountId = id;
    document.getElementById("btn-conta1").className = id === "conta1"
        ? "tab-active rounded-xl px-6 py-2.5 text-sm font-bold transition-all"
        : "tab-inactive rounded-xl px-6 py-2.5 text-sm font-bold transition-all";
    document.getElementById("btn-conta2").className = id === "conta2"
        ? "tab-active rounded-xl px-6 py-2.5 text-sm font-bold transition-all"
        : "tab-inactive rounded-xl px-6 py-2.5 text-sm font-bold transition-all";
    updateUIFromState();
};

function formatBRL(value) {
    return Number(value || 0).toLocaleString("pt-BR", { style: "currency", currency: "BRL" });
}

function createTextElement(tagName, className, text) {
    const element = document.createElement(tagName);
    if (className) {
        element.className = className;
    }
    element.textContent = text;
    return element;
}

function renderTransactionItem(transaction) {
    const item = document.createElement("div");
    item.className = "transaction-item group flex items-center justify-between rounded-2xl p-4 transition-all";

    const left = document.createElement("div");
    left.className = "flex items-center gap-3";

    const iconWrapper = document.createElement("div");
    iconWrapper.className = `flex h-8 w-8 items-center justify-center rounded-full ${transaction.type === "income" ? "income-icon" : "expense-icon"}`;

    const icon = document.createElement("i");
    icon.setAttribute("data-lucide", transaction.type === "income" ? "arrow-up-right" : "arrow-down-right");
    icon.className = "h-4 w-4";
    iconWrapper.appendChild(icon);

    const info = document.createElement("div");
    info.appendChild(createTextElement("p", "text-xs font-bold text-[var(--text-main)]", transaction.desc));
    info.appendChild(createTextElement("p", "text-[9px] font-medium uppercase text-[var(--text-soft)]", `${formatDisplayDate(transaction.date)} • ${getCategoryLabel(transaction.category)}`));

    left.appendChild(iconWrapper);
    left.appendChild(info);

    const right = document.createElement("div");
    right.className = "flex items-center gap-4";
    right.appendChild(createTextElement("p", `text-sm font-bold ${transaction.type === "income" ? "income-text" : "expense-text"}`, formatBRL(transaction.amount)));

    const editButton = document.createElement("button");
    editButton.type = "button";
    editButton.className = "icon-btn transaction-action-btn transition-all";
    editButton.setAttribute("aria-label", "Editar transação");
    editButton.addEventListener("click", () => window.editTx(transaction.id));

    const editIcon = document.createElement("i");
    editIcon.setAttribute("data-lucide", "pencil");
    editIcon.className = "h-4 w-4";
    editButton.appendChild(editIcon);

    const button = document.createElement("button");
    button.type = "button";
    button.className = "icon-btn transaction-action-btn transition-all";
    button.setAttribute("aria-label", "Excluir transação");
    button.addEventListener("click", () => window.deleteTx(transaction.id));

    const deleteIcon = document.createElement("i");
    deleteIcon.setAttribute("data-lucide", "x");
    deleteIcon.className = "h-4 w-4";
    button.appendChild(deleteIcon);

    right.appendChild(editButton);
    right.appendChild(button);
    item.appendChild(left);
    item.appendChild(right);

    return item;
}

function getFilteredTransactions(transactions) {
    const searchValue = document.getElementById("searchInput")?.value.trim().toLowerCase() || "";
    const categoryValue = document.getElementById("filterCategory")?.value || "all";
    const monthValue = document.getElementById("filterMonth")?.value || "";
    const typeValue = document.getElementById("filterType")?.value || "all";

    return transactions.filter((transaction) => {
        const matchesSearch = !searchValue || transaction.desc.toLowerCase().includes(searchValue);
        const matchesCategory = categoryValue === "all" || transaction.category === categoryValue;
        const matchesMonth = !monthValue || transaction.date.startsWith(monthValue);
        const matchesType = typeValue === "all" || transaction.type === typeValue;
        return matchesSearch && matchesCategory && matchesMonth && matchesType;
    });
}

function buildHistorySummary(transactions) {
    if (transactions.length === 0) {
        return "Nenhum lançamento encontrado para os filtros atuais.";
    }

    let income = 0;
    let expense = 0;

    transactions.forEach((transaction) => {
        if (transaction.type === "income") {
            income += transaction.amount;
        } else {
            expense += transaction.amount;
        }
    });

    const balance = income - expense;
    return `${transactions.length} lançamento(s) • Entradas ${formatBRL(income)} • Saídas ${formatBRL(expense)} • Saldo ${formatBRL(balance)}`;
}

function buildCategoryChartItem(category, amount, maxAmount) {
    const item = document.createElement("div");
    item.className = "category-chart-item";

    const header = document.createElement("div");
    header.className = "flex items-center justify-between gap-3";
    header.appendChild(createTextElement("span", "text-sm font-semibold", getCategoryLabel(category)));
    header.appendChild(createTextElement("span", "text-xs muted-label", formatBRL(amount)));

    const track = document.createElement("div");
    track.className = "category-chart-track";

    const bar = document.createElement("div");
    bar.className = "category-chart-bar";
    bar.style.width = `${(amount / Math.max(maxAmount, 1)) * 100}%`;
    track.appendChild(bar);

    item.appendChild(header);
    item.appendChild(track);
    return item;
}

function updateCategoryChart(monthlyTransactions) {
    const categoryChart = document.getElementById("categoryChart");
    if (!categoryChart) return;

    const expenseTotals = monthlyTransactions
        .filter((transaction) => transaction.type === "expense")
        .reduce((accumulator, transaction) => {
            accumulator[transaction.category] = (accumulator[transaction.category] || 0) + transaction.amount;
            return accumulator;
        }, {});

    const topCategories = Object.entries(expenseTotals)
        .sort((a, b) => b[1] - a[1])
        .slice(0, 5);

    categoryChart.innerHTML = "";

    if (topCategories.length === 0) {
        categoryChart.appendChild(createTextElement("p", "text-sm muted-label", "Sem despesas no mês para gerar gráfico por categoria."));
        return;
    }

    const maxAmount = topCategories[0][1];
    topCategories.forEach(([category, amount]) => {
        categoryChart.appendChild(buildCategoryChartItem(category, amount, maxAmount));
    });
}

function updateChart(monthlyTransactions) {
    const monthValue = getSelectedMonth();
    const chartMonthLabel = document.getElementById("chartMonthLabel");
    const monthlyIncome = document.getElementById("monthlyIncome");
    const monthlyExpense = document.getElementById("monthlyExpense");
    const monthlyNet = document.getElementById("monthlyNet");
    const monthlyDonut = document.getElementById("monthlyDonut");
    const incomeBar = document.getElementById("incomeBar");
    const expenseBar = document.getElementById("expenseBar");

    let income = 0;
    let expense = 0;

    monthlyTransactions.forEach((transaction) => {
        if (transaction.type === "income") {
            income += transaction.amount;
        } else {
            expense += transaction.amount;
        }
    });

    const maxValue = Math.max(income, expense, 1);
    const total = Math.max(income + expense, 1);
    const incomeAngle = `${(income / total) * 360}deg`;
    const net = income - expense;

    if (chartMonthLabel) chartMonthLabel.textContent = getMonthLabel(monthValue);
    if (monthlyIncome) monthlyIncome.textContent = formatBRL(income);
    if (monthlyExpense) monthlyExpense.textContent = formatBRL(expense);
    if (monthlyNet) monthlyNet.textContent = formatBRL(net);
    if (monthlyDonut) {
        monthlyDonut.style.setProperty("--income-angle", incomeAngle);
    }
    if (incomeBar) incomeBar.style.width = `${(income / maxValue) * 100}%`;
    if (expenseBar) expenseBar.style.width = `${(expense / maxValue) * 100}%`;
    updateCategoryChart(monthlyTransactions);
}

// ---- Comparativo mensal ----

function formatSignedBRL(value) {
    const sign = value > 0 ? "+" : value < 0 ? "−" : "";
    return `${sign}${formatBRL(Math.abs(value))}`;
}

function formatVariation(variation) {
    if (variation.pct === null) {
        return `${formatSignedBRL(variation.delta)} (novo)`;
    }
    const pctText = `${variation.pct > 0 ? "+" : variation.pct < 0 ? "−" : ""}${Math.abs(variation.pct).toFixed(1).replace(".", ",")}%`;
    return `${formatSignedBRL(variation.delta)} (${pctText})`;
}

// "goodWhenUp": receitas/saldo subindo é bom; despesas subindo é ruim.
function variationPresentation(variation, goodWhenUp) {
    if (variation.delta === 0) {
        return { arrow: "→", className: "variation-flat", label: "sem mudança" };
    }
    const wentUp = variation.delta > 0;
    const isGood = wentUp === goodWhenUp;
    return {
        arrow: wentUp ? "▲" : "▼",
        className: isGood ? "variation-good" : "variation-bad",
        label: wentUp ? "aumentou" : "diminuiu"
    };
}

function buildComparisonCard(title, variation, goodWhenUp, previousMonthLabel) {
    const presentation = variationPresentation(variation, goodWhenUp);
    const card = document.createElement("div");
    card.className = "soft-card min-w-0 rounded-[1.3rem] p-4 metric-surface";

    card.appendChild(createTextElement("p", "text-[10px] font-bold uppercase tracking-[0.24em] muted-label", title));
    card.appendChild(createTextElement("strong", "mt-2 block font-outfit text-lg", formatBRL(variation.current)));

    const deltaLine = document.createElement("p");
    deltaLine.className = `variation-line mt-1 text-sm font-bold ${presentation.className}`;
    deltaLine.textContent = `${presentation.arrow} ${formatVariation(variation)}`;
    deltaLine.setAttribute("aria-label", `${title} ${presentation.label} ${formatVariation(variation)} em relação ao mês anterior`);
    card.appendChild(deltaLine);

    card.appendChild(createTextElement("p", "mt-1 text-[11px] muted-label", `antes: ${formatBRL(variation.previous)} (${previousMonthLabel})`));
    return card;
}

function buildCategoryComparisonItem(row) {
    const presentation = variationPresentation(row, false);
    const item = document.createElement("div");
    item.className = "category-comparison-item";

    const header = document.createElement("div");
    header.className = "flex flex-wrap items-baseline justify-between gap-x-3 gap-y-1";
    header.appendChild(createTextElement("span", "text-sm font-semibold", getCategoryLabel(row.category)));
    header.appendChild(createTextElement("span", "text-sm font-bold", formatBRL(row.current)));
    item.appendChild(header);

    const detail = document.createElement("div");
    detail.className = "mt-0.5 flex flex-wrap items-baseline justify-between gap-x-3 gap-y-1";
    detail.appendChild(createTextElement("span", "text-[11px] muted-label", `mês anterior: ${formatBRL(row.previous)}`));
    const delta = createTextElement("span", `text-xs font-bold ${presentation.className}`, `${presentation.arrow} ${formatVariation(row)}`);
    delta.setAttribute("aria-label", `${getCategoryLabel(row.category)} ${presentation.label} ${formatVariation(row)} em relação ao mês anterior`);
    detail.appendChild(delta);
    item.appendChild(detail);

    return item;
}

function buildSixMonthsChart(transactions, selectedMonth) {
    const container = document.getElementById("sixMonthsChart");
    if (!container) return;
    container.innerHTML = "";

    const series = lastMonthsSeries(transactions, selectedMonth, 6);
    const maxValue = Math.max(...series.flatMap((month) => [month.income, month.expense]), 1);
    const shortMonth = (monthValue) => {
        const [year, month] = monthValue.split("-").map(Number);
        return new Date(year, month - 1, 1)
            .toLocaleDateString("pt-BR", { month: "short" })
            .replace(".", "");
    };

    series.forEach((month) => {
        const column = document.createElement("button");
        column.type = "button";
        column.className = `six-months-column${month.month === selectedMonth ? " six-months-column-selected" : ""}`;
        column.title = `${getMonthLabel(month.month)}: receitas ${formatBRL(month.income)}, despesas ${formatBRL(month.expense)}`;
        column.setAttribute("aria-label", `Ver resumo de ${getMonthLabel(month.month)}`);
        column.addEventListener("click", () => setSelectedMonth(month.month));

        const bars = document.createElement("span");
        bars.className = "six-months-bars";

        const incomeBar = document.createElement("span");
        incomeBar.className = "six-months-bar income-bar";
        incomeBar.style.height = `${Math.max((month.income / maxValue) * 100, month.income > 0 ? 3 : 0)}%`;

        const expenseBar = document.createElement("span");
        expenseBar.className = "six-months-bar expense-bar";
        expenseBar.style.height = `${Math.max((month.expense / maxValue) * 100, month.expense > 0 ? 3 : 0)}%`;

        bars.appendChild(incomeBar);
        bars.appendChild(expenseBar);
        column.appendChild(bars);
        column.appendChild(createTextElement("span", "six-months-label", shortMonth(month.month)));
        container.appendChild(column);
    });
}

function updateComparisonUI(transactions) {
    const selectedMonth = getSelectedMonth();
    const comparison = compareMonths(transactions, selectedMonth);
    const previousLabel = getMonthLabel(comparison.previousMonth);
    const selectedLabel = getMonthLabel(selectedMonth);

    const subtitle = document.getElementById("comparisonSubtitle");
    if (subtitle) {
        subtitle.textContent = `${selectedLabel} comparado a ${previousLabel}, na conta selecionada.`;
    }
    const monthLabel = document.getElementById("comparisonMonthLabel");
    if (monthLabel) monthLabel.textContent = selectedLabel;

    const totals = document.getElementById("comparisonTotals");
    if (totals) {
        totals.innerHTML = "";
        if (comparison.current.count === 0 && comparison.previous.count === 0) {
            totals.appendChild(createTextElement(
                "p",
                "text-sm muted-label min-[520px]:col-span-3",
                `Sem lançamentos em ${selectedLabel} nem em ${previousLabel} nesta conta. Registre uma movimentação ou navegue para outro mês.`
            ));
        } else {
            totals.appendChild(buildComparisonCard("Receitas", comparison.income, true, previousLabel));
            totals.appendChild(buildComparisonCard("Despesas", comparison.expense, false, previousLabel));
            totals.appendChild(buildComparisonCard("Saldo do mês", comparison.net, true, previousLabel));
        }
    }

    const categoryContainer = document.getElementById("categoryComparison");
    if (categoryContainer) {
        categoryContainer.innerHTML = "";
        const rows = categoryComparison(transactions, selectedMonth);
        if (rows.length === 0) {
            categoryContainer.appendChild(createTextElement(
                "p",
                "text-sm muted-label",
                "Sem despesas nos dois meses para comparar por categoria."
            ));
        } else {
            rows.forEach((row) => categoryContainer.appendChild(buildCategoryComparisonItem(row)));
        }
    }

    buildSixMonthsChart(transactions, selectedMonth);

    // Seletor de mês: não avança além do mês atual.
    const nextButton = document.getElementById("nextMonthButton");
    if (nextButton) {
        const atCurrentMonth = selectedMonth >= getCurrentMonthValue();
        nextButton.disabled = atCurrentMonth;
        nextButton.classList.toggle("month-nav-btn-disabled", atCurrentMonth);
    }
    const todayButton = document.getElementById("currentMonthButton");
    if (todayButton) {
        todayButton.classList.toggle("hidden", selectedMonth === getCurrentMonthValue());
    }
}

function attachMonthSelectorHandlers() {
    document.getElementById("prevMonthButton")?.addEventListener("click", () => {
        setSelectedMonth(shiftMonth(getSelectedMonth(), -1));
    });
    document.getElementById("nextMonthButton")?.addEventListener("click", () => {
        const next = shiftMonth(getSelectedMonth(), 1);
        if (next <= getCurrentMonthValue()) {
            setSelectedMonth(next);
        }
    });
    document.getElementById("currentMonthButton")?.addEventListener("click", () => {
        setSelectedMonth(getCurrentMonthValue());
    });
}

function buildGoalItem(category, goalAmount, spentAmount) {
    const wrapper = document.createElement("div");
    wrapper.className = "soft-card rounded-[1.2rem] p-4";

    const header = document.createElement("div");
    header.className = "flex items-center justify-between gap-4";
    header.appendChild(createTextElement("strong", "font-outfit text-sm", getCategoryLabel(category)));
    header.appendChild(createTextElement("span", "text-xs muted-label", `Meta ${formatBRL(goalAmount)}`));

    const remaining = goalAmount - spentAmount;
    const exceeded = remaining < 0;
    const info = createTextElement(
        "p",
        `mt-2 text-sm ${exceeded ? "expense-text" : "muted-label"}`,
        exceeded ? `Excedido em ${formatBRL(Math.abs(remaining))}` : `Restante ${formatBRL(remaining)}`
    );

    const progressTrack = document.createElement("div");
    progressTrack.className = "goal-track mt-3";

    const progressBar = document.createElement("div");
    progressBar.className = `goal-bar ${exceeded ? "goal-bar-danger" : "goal-bar-safe"}`;
    progressBar.style.width = `${Math.min((spentAmount / Math.max(goalAmount, 1)) * 100, 100)}%`;
    progressTrack.appendChild(progressBar);

    const footer = createTextElement("p", "mt-2 text-xs muted-label", `Gasto no mês: ${formatBRL(spentAmount)}`);

    wrapper.appendChild(header);
    wrapper.appendChild(info);
    wrapper.appendChild(progressTrack);
    wrapper.appendChild(footer);
    return wrapper;
}

function updateGoalsUI(monthlyTransactions) {
    const goalsList = document.getElementById("goalsList");
    if (!goalsList) return;

    goalsList.innerHTML = "";
    const entries = Object.entries(window.appState.data.goals || {}).filter(([, amount]) => Number(amount) > 0);

    if (entries.length === 0) {
        goalsList.appendChild(createTextElement("p", "text-sm muted-label", "Defina metas mensais para acompanhar seus limites por categoria."));
        return;
    }

    entries.forEach(([category, amount]) => {
        const spentAmount = monthlyTransactions
            .filter((transaction) => transaction.type === "expense" && transaction.category === category)
            .reduce((sum, transaction) => sum + transaction.amount, 0);

        goalsList.appendChild(buildGoalItem(category, Number(amount), spentAmount));
    });
}

function updateEmptyState(filteredTransactions, allTransactions) {
    const title = document.getElementById("emptyStateTitle");
    const text = document.getElementById("emptyStateText");
    if (!title || !text) return;

    if (allTransactions.length === 0) {
        title.textContent = "Nenhum registro ainda.";
        text.textContent = "Adicione sua primeira movimentação para começar a acompanhar o saldo.";
        return;
    }

    if (filteredTransactions.length === 0) {
        title.textContent = "Nenhum resultado para os filtros.";
        text.textContent = "Tente limpar os filtros ou escolher outro período/categoria.";
    }
}

function clearFilters() {
    const searchInput = document.getElementById("searchInput");
    const filterCategory = document.getElementById("filterCategory");
    const filterMonth = document.getElementById("filterMonth");
    const filterType = document.getElementById("filterType");

    if (searchInput) searchInput.value = "";
    if (filterCategory) filterCategory.value = "all";
    if (filterMonth) filterMonth.value = "";
    if (filterType) filterType.value = "all";
    updateUIFromState();
}

function updateUIFromState() {
    const data = window.appState.data;
    const activeId = window.appState.activeAccountId;
    const accountData = data.accounts[activeId];
    const transactions = accountData.transactions;
    const filteredTransactions = getFilteredTransactions(transactions);
    const monthlyTransactions = getMonthlyTransactions(transactions);

    document.getElementById("userNameDisplay").innerText = data.userName;
    document.getElementById("accountLabel").innerText = `Conta ${accountData.name}`;

    const list = document.getElementById("transactionList");
    const empty = document.getElementById("emptyState");
    const historySummary = document.getElementById("historySummary");
    list.innerHTML = "";

    let balance = 0;
    let income = 0;
    let expense = 0;

    transactions.forEach((transaction) => {
        if (transaction.type === "income") {
            income += transaction.amount;
            balance += transaction.amount;
        } else {
            expense += transaction.amount;
            balance -= transaction.amount;
        }
    });

    if (filteredTransactions.length === 0) {
        empty.classList.remove("hidden");
        updateEmptyState(filteredTransactions, transactions);
    } else {
        empty.classList.add("hidden");
        filteredTransactions.slice().reverse().forEach((transaction) => list.appendChild(renderTransactionItem(transaction)));
    }

    if (historySummary) {
        historySummary.textContent = buildHistorySummary(filteredTransactions);
    }

    document.getElementById("totalBalance").innerText = formatBRL(balance);

    // Entradas/Saídas do topo acompanham o mês selecionado (o saldo acima
    // continua sendo o saldo geral da conta).
    const monthSummary = summarizeMonth(transactions, getSelectedMonth());
    const periodText = `em ${getMonthLabel(getSelectedMonth())}`;
    document.getElementById("incomeTotal").innerText = formatBRL(monthSummary.income);
    document.getElementById("expenseTotal").innerText = formatBRL(monthSummary.expense);
    const incomePeriodLabel = document.getElementById("incomePeriodLabel");
    if (incomePeriodLabel) incomePeriodLabel.textContent = periodText;
    const expensePeriodLabel = document.getElementById("expensePeriodLabel");
    if (expensePeriodLabel) expensePeriodLabel.textContent = periodText;

    updateChart(monthlyTransactions);
    updateGoalsUI(monthlyTransactions);
    updateComparisonUI(transactions);
    refreshIcons();
}

window.editTx = (id) => {
    const activeId = window.appState.activeAccountId;
    const transaction = window.appState.data.accounts[activeId].transactions.find((item) => item.id === id);
    if (!transaction) return;

    document.getElementById("editingTransactionId").value = String(transaction.id);
    document.getElementById("desc").value = transaction.desc;
    document.getElementById("amount").value = String(transaction.amount);
    document.getElementById("type").value = transaction.type;
    document.getElementById("category").value = transaction.category;
    document.getElementById("transactionDate").value = toInputDateValue(transaction.date);
    setFormMode(true);
    document.getElementById("desc")?.focus();
};

window.deleteTx = async (id) => {
    const activeId = window.appState.activeAccountId;
    const transaction = window.appState.data.accounts[activeId].transactions.find((item) => item.id === id);
    if (!transaction) return;

    const confirmed = confirm(`Excluir o lançamento "${transaction.desc}" de ${formatBRL(transaction.amount)}? Essa ação não pode ser desfeita.`);
    if (!confirmed) return;

    window.appState.data.accounts[activeId].transactions = window.appState.data.accounts[activeId].transactions.filter((item) => item.id !== id);
    await saveToCloud();
    if (document.getElementById("editingTransactionId")?.value === String(id)) {
        resetTransactionForm();
    }
    updateUIFromState();
    showToast("Lançamento excluído.");
};

window.clearCurrentAccount = async () => {
    const activeId = window.appState.activeAccountId;
    const accountData = window.appState.data.accounts[activeId];
    const count = accountData.transactions.length;

    if (count === 0) {
        showToast("Esta conta já está sem lançamentos.");
        return;
    }

    const typed = prompt(`Isso apaga TODOS os ${count} lançamento(s) da conta ${accountData.name}, sem desfazer. Para confirmar, digite LIMPAR:`);
    if (typed === null) return;
    if (typed.trim().toUpperCase() !== "LIMPAR") {
        showToast("Limpeza cancelada: a palavra de confirmação não confere.");
        return;
    }

    accountData.transactions = [];
    await saveToCloud();
    resetTransactionForm();
    updateUIFromState();
    showToast("Histórico da conta apagado.");
};

function attachFormHandler() {
    const financeForm = document.getElementById("financeForm");
    financeForm.addEventListener("submit", async (event) => {
        event.preventDefault();

        const activeId = window.appState.activeAccountId;
        const editingId = document.getElementById("editingTransactionId").value;
        const description = document.getElementById("desc").value.trim();
        const amount = parseFloat(document.getElementById("amount").value);
        const transactionDate = document.getElementById("transactionDate").value || getTodayInputValue();

        if (!description) {
            showToast("Digite uma descrição para o registro.");
            return;
        }

        if (!Number.isFinite(amount) || amount <= 0) {
            showToast("Digite um valor maior que zero.");
            return;
        }

        const transaction = {
            id: editingId ? Number(editingId) : Date.now(),
            desc: description,
            amount,
            type: document.getElementById("type").value,
            category: document.getElementById("category").value,
            date: transactionDate
        };

        if (editingId) {
            window.appState.data.accounts[activeId].transactions = window.appState.data.accounts[activeId].transactions.map((item) => (
                item.id === Number(editingId) ? transaction : item
            ));
        } else {
            window.appState.data.accounts[activeId].transactions.push(transaction);
        }

        await saveToCloud();
        resetTransactionForm();
        updateUIFromState();
        showToast(editingId ? "Registro atualizado com sucesso." : "Registro criado com sucesso.");
    });

    document.getElementById("cancelEditButton")?.addEventListener("click", resetTransactionForm);
}

function attachFilterHandlers() {
    document.getElementById("searchInput")?.addEventListener("input", updateUIFromState);
    document.getElementById("filterCategory")?.addEventListener("change", updateUIFromState);
    document.getElementById("filterMonth")?.addEventListener("change", updateUIFromState);
    document.getElementById("filterType")?.addEventListener("change", updateUIFromState);
    document.getElementById("clearFiltersButton")?.addEventListener("click", clearFilters);
}

function attachGoalHandler() {
    document.getElementById("goalForm")?.addEventListener("submit", async (event) => {
        event.preventDefault();

        const goalCategory = document.getElementById("goalCategory")?.value;
        const goalAmount = parseFloat(document.getElementById("goalAmount")?.value || "0");

        if (!goalCategory) return;
        if (!Number.isFinite(goalAmount) || goalAmount < 0) {
            showToast("Digite um valor de meta válido.");
            return;
        }

        window.appState.data.goals[goalCategory] = goalAmount;
        await saveToCloud();
        document.getElementById("goalAmount").value = "";
        updateUIFromState();
        showToast("Meta salva com sucesso.");
    });
}

async function init() {
    updateStorageModeBadge();
    attachFormHandler();
    attachFilterHandlers();
    attachGoalHandler();
    attachMonthSelectorHandlers();
    refreshIcons();
    resetTransactionForm();

    if (!firebaseEnabled) {
        await startOfflineMode();
        return;
    }

    onAuthStateChanged(auth, async (user) => {
        if (!user) {
            window.appState.isLoggedIn = false;
            setAuthNotice("Entre com seu email e senha.");
            showScreen("login-screen");
            return;
        }

        await bootstrapUserData();
        await enterApp();
    });
}

window.addEventListener("load", init);
