import { initializeApp } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-app.js";
import {
    createUserWithEmailAndPassword,
    getAuth,
    onAuthStateChanged,
    signInWithEmailAndPassword,
    signOut
} from "https://www.gstatic.com/firebasejs/11.6.1/firebase-auth.js";
import { getFirestore, doc, getDoc, onSnapshot, setDoc } from "https://www.gstatic.com/firebasejs/11.6.1/firebase-firestore.js";
import { hasLocalFirebaseConfig, localFirebaseConfig } from "./firebase-config.js";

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
    accounts: {
        conta1: { name: "Principal", transactions: [] },
        conta2: { name: "Reserva", transactions: [] }
    }
};

window.appState = {
    isLoggedIn: false,
    activeAccountId: "conta1",
    data: structuredClone(defaultState)
};

function cloneDefaultState() {
    return structuredClone(defaultState);
}

function normalizeTransactions(transactions) {
    if (!Array.isArray(transactions)) return [];

    return transactions
        .map((transaction) => ({
            id: transaction.id || Date.now() + Math.floor(Math.random() * 1000),
            desc: transaction.desc || "Sem descrição",
            amount: Number(transaction.amount || 0),
            type: transaction.type === "income" ? "income" : "expense",
            date: transaction.date || new Date().toLocaleDateString("pt-BR")
        }))
        .filter((transaction) => Number.isFinite(transaction.amount) && transaction.amount > 0);
}

function normalizeDataShape(data) {
    const source = data && typeof data === "object" ? data : {};
    const normalized = cloneDefaultState();

    normalized.userName = source.userName || defaultState.userName;
    normalized.userEmail = source.userEmail || defaultState.userEmail;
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
    badge.innerText = firebaseEnabled ? "Salvo na nuvem" : "Configure o Firebase";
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
    localStorage.setItem(STORAGE_KEY, JSON.stringify(window.appState.data));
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
    const raw = localStorage.getItem(STORAGE_KEY);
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
        return "O Firestore negou acesso. Revise as regras do banco.";
    case "unavailable":
        return "O Firebase está indisponível no momento.";
    default:
        return error?.message || "Ocorreu um erro inesperado no Firebase.";
    }
}

async function startOfflineMode() {
    await loadFromLocal();
    updateStorageModeBadge();
    setAuthNotice("Preencha o arquivo js/firebase-config.js com as credenciais do seu projeto Firebase para ativar o login real.");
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
    setAuthNotice("Entre com o email e a senha do seu projeto.");
    showScreen("login-screen");
};

window.showRegisterScreen = () => {
    clearSensitiveInputs();
    setAuthNotice("Crie sua conta para acessar seu painel financeiro.");
    showScreen("register-screen");
};

window.handleRegister = async () => {
    if (!firebaseEnabled) {
        showToast("Configure o Firebase antes de criar contas.");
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
        showToast("Configure o Firebase antes de usar o login.");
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

function renderTransactionItem(transaction) {
    const item = document.createElement("div");
    item.className = "transaction-item group flex items-center justify-between rounded-2xl p-4 transition-all";
    item.innerHTML = `
        <div class="flex items-center gap-3">
            <div class="flex h-8 w-8 items-center justify-center rounded-full ${transaction.type === "income" ? "income-icon" : "expense-icon"}">
                <i data-lucide="${transaction.type === "income" ? "arrow-up-right" : "arrow-down-right"}" class="h-4 w-4"></i>
            </div>
            <div>
                <p class="text-xs font-bold text-[var(--text-main)]">${transaction.desc}</p>
                <p class="text-[9px] font-medium uppercase text-[var(--text-soft)]">${transaction.date}</p>
            </div>
        </div>
        <div class="flex items-center gap-4">
            <p class="text-sm font-bold ${transaction.type === "income" ? "income-text" : "expense-text"}">${formatBRL(transaction.amount)}</p>
            <button onclick="deleteTx(${transaction.id})" class="icon-btn opacity-0 transition-all group-hover:opacity-100">
                <i data-lucide="x" class="h-4 w-4"></i>
            </button>
        </div>
    `;
    return item;
}

function updateUIFromState() {
    const data = window.appState.data;
    const activeId = window.appState.activeAccountId;
    const accountData = data.accounts[activeId];
    const transactions = accountData.transactions;

    document.getElementById("userNameDisplay").innerText = data.userName;
    document.getElementById("accountLabel").innerText = `Conta ${accountData.name}`;

    const list = document.getElementById("transactionList");
    const empty = document.getElementById("emptyState");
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

    if (transactions.length === 0) {
        empty.classList.remove("hidden");
    } else {
        empty.classList.add("hidden");
        transactions.slice().reverse().forEach((transaction) => list.appendChild(renderTransactionItem(transaction)));
    }

    document.getElementById("totalBalance").innerText = formatBRL(balance);
    document.getElementById("incomeTotal").innerText = formatBRL(income);
    document.getElementById("expenseTotal").innerText = formatBRL(expense);
    refreshIcons();
}

window.deleteTx = async (id) => {
    const activeId = window.appState.activeAccountId;
    window.appState.data.accounts[activeId].transactions = window.appState.data.accounts[activeId].transactions.filter((transaction) => transaction.id !== id);
    await saveToCloud();
    updateUIFromState();
};

window.clearCurrentAccount = async () => {
    const shouldClear = confirm("Deseja apagar o histórico desta conta?");
    if (!shouldClear) return;

    const activeId = window.appState.activeAccountId;
    window.appState.data.accounts[activeId].transactions = [];
    await saveToCloud();
    updateUIFromState();
};

function attachFormHandler() {
    const financeForm = document.getElementById("financeForm");
    financeForm.addEventListener("submit", async (event) => {
        event.preventDefault();

        const activeId = window.appState.activeAccountId;
        const description = document.getElementById("desc").value.trim();
        const amount = parseFloat(document.getElementById("amount").value);

        if (!description) {
            showToast("Digite uma descrição para o registro.");
            return;
        }

        if (!Number.isFinite(amount) || amount <= 0) {
            showToast("Digite um valor maior que zero.");
            return;
        }

        const transaction = {
            id: Date.now(),
            desc: description,
            amount,
            type: document.getElementById("type").value,
            date: new Date().toLocaleDateString("pt-BR")
        };

        window.appState.data.accounts[activeId].transactions.push(transaction);
        await saveToCloud();
        financeForm.reset();
        updateUIFromState();
    });
}

async function init() {
    updateStorageModeBadge();
    attachFormHandler();
    refreshIcons();

    if (!firebaseEnabled) {
        await startOfflineMode();
        return;
    }

    onAuthStateChanged(auth, async (user) => {
        if (!user) {
            window.appState.isLoggedIn = false;
            setAuthNotice("Entre com o email e a senha do seu projeto.");
            showScreen("login-screen");
            return;
        }

        await bootstrapUserData();
        await enterApp();
    });
}

window.addEventListener("load", init);
