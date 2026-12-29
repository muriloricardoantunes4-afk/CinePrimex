"use strict";

const collections = {
  movies: "Filmes",
  series: "Séries",
  animes: "Animes",
  liveTv: "TV ao vivo"
};

const supportedFormats = new Set(["mp4", "hls"]);
const video = document.querySelector("#player");
const grid = document.querySelector("#catalog-grid");
const catalogMessage = document.querySelector("#catalog-message");
const connectionStatus = document.querySelector("#connection-status");
const collectionTitle = document.querySelector("#collection-title");
const detailsPanel = document.querySelector("#details");
const sourcesPanel = document.querySelector("#sources");
const playbackMessage = document.querySelector("#playback-message");
const playerSection = document.querySelector("#player-section");
const playerStatus = document.querySelector("#player-status");
const searchInput = document.querySelector("#search");

let catalog = null;
let activeCollection = "movies";
let selectedItem = null;

function textValue(value) {
  return typeof value === "string" ? value.trim() : "";
}

function metadataValue(value) {
  if (typeof value === "number" && Number.isInteger(value)) return String(value);
  return textValue(value);
}

function safeHttpsUrl(value) {
  if (typeof value !== "string" || value.trim() !== value || /\s/.test(value)) {
    return "";
  }

  try {
    const parsed = new URL(value);
    if (parsed.protocol !== "https:" || !parsed.hostname || parsed.username || parsed.password) {
      return "";
    }
    return parsed.href;
  } catch {
    return "";
  }
}

function posterNode(item, className) {
  const holder = document.createElement("div");
  holder.className = "poster-placeholder";
  holder.textContent = "CAPA INDISPONÍVEL";

  const imageUrl = safeHttpsUrl(textValue(item.image));
  if (!imageUrl) return holder;

  const image = document.createElement("img");
  image.loading = "lazy";
  image.alt = `Capa: ${textValue(item.title)}`;
  image.src = imageUrl;
  image.addEventListener("load", () => {
    holder.replaceChildren(image);
    image.className = className;
  }, { once: true });
  image.addEventListener("error", () => {
    image.remove();
  }, { once: true });
  return holder;
}

function currentItems() {
  if (!catalog || !Array.isArray(catalog[activeCollection])) return [];
  const seen = new Set();
  return catalog[activeCollection].filter((item) => {
    if (!item || typeof item !== "object" || Array.isArray(item)) return false;
    const id = textValue(item.id);
    const title = textValue(item.title);
    if (!id || !title || seen.has(id.toLowerCase())) return false;
    seen.add(id.toLowerCase());
    return true;
  });
}

function renderCatalog() {
  catalogMessage.classList.remove("is-loading");
  const query = searchInput.value.trim().toLocaleLowerCase();
  const items = currentItems().filter((item) => {
    const title = textValue(item.title).toLocaleLowerCase();
    const description = textValue(item.description).toLocaleLowerCase();
    return title.includes(query) || description.includes(query);
  });

  grid.replaceChildren();
  if (items.length === 0) {
    catalogMessage.textContent = query
      ? "Nenhum resultado corresponde à pesquisa."
      : "Nenhum título foi fornecido para esta seção.";
    catalogMessage.hidden = false;
    return;
  }

  catalogMessage.hidden = true;
  for (const item of items) {
    const card = document.createElement("button");
    card.type = "button";
    card.className = "catalog-card";
    card.setAttribute("aria-label", `Ver detalhes: ${textValue(item.title)}`);
    card.append(posterNode(item, ""));

    const title = document.createElement("span");
    title.className = "card-title";
    title.textContent = textValue(item.title);
    card.append(title);
    card.addEventListener("click", () => openDetails(item));
    grid.append(card);
  }
}

function playableSources(item) {
  if (!Array.isArray(item.sources)) return [];

  return item.sources.filter((source) => {
    if (!source || typeof source !== "object" || Array.isArray(source)) return false;
    if (!supportedFormats.has(textValue(source.format).toLowerCase())) return false;
    if (!safeHttpsUrl(source.url)) return false;

    const format = textValue(source.format).toLowerCase();
    if (format === "mp4") return video.canPlayType("video/mp4") !== "";
    return video.canPlayType("application/vnd.apple.mpegurl") !== ""
      || video.canPlayType("application/x-mpegURL") !== "";
  });
}

function openDetails(item) {
  selectedItem = item;
  const title = textValue(item.title);
  document.querySelector("#details-title").textContent = title;
  document.querySelector("#details-description").textContent =
    textValue(item.description) || "Descrição não fornecida.";

  const metaParts = [textValue(item.category), metadataValue(item.year)].filter(Boolean);
  document.querySelector("#details-meta").textContent = metaParts.join(" · ");

  const poster = document.querySelector("#details-poster");
  poster.replaceChildren(posterNode(item, ""));
  poster.classList.remove("poster-placeholder");
  if (!textValue(item.image)) poster.classList.add("poster-placeholder");

  sourcesPanel.replaceChildren();
  playbackMessage.textContent = "";
  const available = playableSources(item);
  if (available.length === 0) {
    playbackMessage.textContent =
      "Não há fontes HTTPS compatíveis com este navegador no catálogo.";
  }

  available.forEach((source, index) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = `source-button${index === 0 ? " primary" : ""}`;
    const label = textValue(source.label) || `Fonte ${index + 1}`;
    button.textContent = `Assistir · ${label}`;
    button.addEventListener("click", () => startPlayback(source));
    sourcesPanel.append(button);
  });

  detailsPanel.hidden = false;
  detailsPanel.scrollIntoView({ behavior: "smooth", block: "start" });
  sourcesPanel.querySelector("button")?.focus({ preventScroll: true });
}

function startPlayback(source) {
  const url = safeHttpsUrl(source.url);
  const format = textValue(source.format).toLowerCase();
  if (!url || !supportedFormats.has(format)) {
    playbackMessage.textContent = "Esta fonte não é válida ou compatível.";
    return;
  }

  playerSection.hidden = false;
  document.querySelector("#player-title").textContent = textValue(selectedItem?.title);
  playerStatus.textContent = "Carregando a fonte fornecida...";
  video.pause();
  video.removeAttribute("src");
  video.load();
  video.src = url;
  video.load();
  video.play().then(() => {
    playerStatus.textContent = "";
  }).catch(() => {
    playerStatus.textContent =
      "O navegador não iniciou esta fonte. Ela pode estar indisponível ou exigir um formato diferente.";
  });
  playerSection.scrollIntoView({ behavior: "smooth", block: "start" });
}

function stopPlayback() {
  video.pause();
  video.removeAttribute("src");
  video.load();
  playerSection.hidden = true;
  playerStatus.textContent = "";
}

document.querySelectorAll(".collection-tab").forEach((button) => {
  button.addEventListener("click", () => {
    activeCollection = button.dataset.collection;
    document.querySelectorAll(".collection-tab").forEach((tab) => {
      const active = tab === button;
      tab.classList.toggle("is-active", active);
      tab.setAttribute("aria-selected", String(active));
    });
    collectionTitle.textContent = collections[activeCollection];
    searchInput.value = "";
    detailsPanel.hidden = true;
    selectedItem = null;
    stopPlayback();
    renderCatalog();
  });
});

searchInput.addEventListener("input", renderCatalog);
document.querySelector("#close-details").addEventListener("click", () => {
  detailsPanel.hidden = true;
  selectedItem = null;
});
document.querySelector("#stop-player").addEventListener("click", stopPlayback);
video.addEventListener("error", () => {
  playerStatus.textContent =
    "A reprodução falhou. Verifique a disponibilidade, o formato e as permissões da fonte.";
});

async function loadCatalog() {
  try {
    const response = await fetch("./catalog.json", { cache: "no-store" });
    if (!response.ok) {
      throw new Error(`O catálogo respondeu com HTTP ${response.status}.`);
    }

    let data;
    try {
      data = await response.json();
    } catch {
      throw new Error("O arquivo remoto não contém JSON válido.");
    }

    if (!data || typeof data !== "object" || Array.isArray(data)) {
      throw new Error("O catálogo deve ter um objeto JSON na raiz.");
    }
    for (const key of Object.keys(collections)) {
      if (!Array.isArray(data[key])) {
        throw new Error(`A coleção ${key} não existe ou não é uma lista.`);
      }
    }

    catalog = data;
    connectionStatus.textContent = "Catálogo online";
    renderCatalog();
  } catch (error) {
    catalogMessage.classList.remove("is-loading");
    connectionStatus.textContent = "Catálogo indisponível";
    catalogMessage.textContent =
      error instanceof Error ? error.message : "Falha ao carregar o catálogo.";
    catalogMessage.hidden = false;
    grid.replaceChildren();
  }
}

loadCatalog();
