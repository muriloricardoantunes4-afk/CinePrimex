sub init()
    m.loading = m.top.findNode("loading")
    m.hint = m.top.findNode("hint")
    m.connection = m.top.findNode("connection")
    m.menu = m.top.findNode("menu")
    m.grid = m.top.findNode("catalogGrid")
    m.spinner = m.top.findNode("spinner")
    m.sectionHeading = m.top.findNode("sectionHeading")
    m.searchInput = m.top.findNode("searchInput")
    m.detailsTitle = m.top.findNode("detailsTitle")
    m.detailsMeta = m.top.findNode("detailsMeta")
    m.detailsDescription = m.top.findNode("detailsDescription")
    m.detailView = m.top.findNode("detailView")
    m.detailPoster = m.top.findNode("detailPoster")
    m.detailPosterFallback = m.top.findNode("detailPosterFallback")
    m.detailViewTitle = m.top.findNode("detailViewTitle")
    m.detailViewMeta = m.top.findNode("detailViewMeta")
    m.detailViewDescription = m.top.findNode("detailViewDescription")
    m.detailNotice = m.top.findNode("detailNotice")
    m.detailActions = m.top.findNode("detailActions")
    m.video = m.top.findNode("video")

    m.collectionKeys = ["movies", "series", "animes", "liveTv", "search"]
    m.collectionLabels = ["Filmes", "Séries", "Animes", "TV ao vivo", "Pesquisar"]
    m.activeCollection = "movies"
    m.displayItems = []
    m.catalogReady = false
    m.focusArea = "menu"

    menuContent = CreateObject("roSGNode", "ContentNode")
    for each sectionName in m.collectionLabels
        section = menuContent.createChild("ContentNode")
        section.title = sectionName
    end for
    m.menu.content = menuContent
    m.menu.observeField("itemSelected", "onSelect")
    m.menu.visible = false
    m.searchInput.observeField("text", "onSearchChanged")
    m.searchInput.visible = false
    m.grid.observeField("itemFocused", "onCatalogItemFocused")
    m.grid.observeField("itemSelected", "onCatalogItemSelected")
    m.detailActions.observeField("itemSelected", "onDetailActionSelected")
    m.video.observeField("state", "onVideoStateChanged")
    m.grid.visible = false
    m.catalogTask = CreateObject("roSGNode", "CatalogTask")
    m.catalogTask.observeField("catalogData", "onCatalogLoaded")
    m.catalogTask.observeField("errorMessage", "onCatalogError")
    m.catalog = invalid
    m.currentItem = invalid
    m.playbackSources = []
    m.detailOpen = false
    m.top.setFocus(true)
end sub

sub loadCatalog()
    m.loading.text = "CARREGANDO CINEPRIMEX..."
    m.loading.visible = true
    m.spinner.visible = true
    m.hint.text = "Conectando ao catálogo remoto..."
    m.hint.visible = true
    m.menu.visible = false
    m.grid.visible = false
    m.catalogTask.control = "RUN"
end sub

sub finishLoading(statusMessage as String, isError as Boolean)
    m.spinner.visible = false
    m.loading.visible = false
    m.hint.text = statusMessage
    if isError
        m.connection.text = "Catálogo indisponível"
    else
        m.connection.text = "CATÁLOGO ONLINE"
    end if
    m.menu.visible = true
end sub

sub onCatalogLoaded()
    catalog = m.catalogTask.catalogData
    if type(catalog) <> "roAssociativeArray" then return
    m.catalog = catalog
    m.catalogReady = true

    itemCount = m.catalogTask.itemCount
    duplicateCount = m.catalogTask.duplicateCount
    if itemCount = 0
        statusMessage = "Catálogo remoto vazio: nenhum item cadastrado."
    else
        statusMessage = "Catálogo carregado: " + Str(itemCount).Trim() + " itens."
    end if
    if duplicateCount > 0
        statusMessage = statusMessage + " " + Str(duplicateCount).Trim() + " IDs duplicados ignorados."
    end if
    finishLoading(statusMessage, false)
    refreshCatalogGrid()
    m.menu.setFocus(true)
    m.focusArea = "menu"
end sub

sub onCatalogError()
    errorMessage = m.catalogTask.errorMessage
    if type(errorMessage) <> "String" or errorMessage = "" then return
    m.catalog = invalid
    m.catalogReady = false
    m.displayItems = []
    m.grid.content = CreateObject("roSGNode", "ContentNode")
    m.grid.visible = false
    clearDetails()
    finishLoading(errorMessage, true)
    m.menu.setFocus(true)
    m.focusArea = "menu"
end sub

sub onSelect()
    index = m.menu.itemSelected
    if type(index) <> "Integer" and type(index) <> "LongInteger" then return
    if index < 0 or index >= m.collectionKeys.count() then return

    m.activeCollection = m.collectionKeys[index]
    m.sectionHeading.text = UCase(m.collectionLabels[index])
    if m.activeCollection = "search"
        m.searchInput.visible = true
        m.searchInput.text = ""
        m.focusArea = "search"
        m.searchInput.setFocus(true)
    else
        m.searchInput.visible = false
        m.searchInput.text = ""
        m.focusArea = "menu"
    end if
    refreshCatalogGrid()
end sub

sub onSearchChanged()
    if m.activeCollection <> "search" or not m.catalogReady then return
    refreshCatalogGrid()
end sub

function searchCatalogItems(query as String) as Object
    results = []
    normalizedQuery = LCase(Trim(query))
    if normalizedQuery = "" then return results

    for each collectionName in ["movies", "series", "animes"]
        if not m.catalog.DoesExist(collectionName) then continue for
        collection = m.catalog[collectionName]
        if type(collection) <> "roArray" then continue for

        for each item in collection
            if type(item) <> "roAssociativeArray" then continue for
            title = catalogFieldText(item, "title")
            description = catalogFieldText(item, "description")
            if Instr(1, LCase(title), normalizedQuery) > 0 or Instr(1, LCase(description), normalizedQuery) > 0
                results.Push(item)
            end if
        end for
    end for
    return results
end function

sub refreshCatalogGrid()
    root = CreateObject("roSGNode", "ContentNode")
    m.displayItems = []
    clearDetails()

    if not m.catalogReady or type(m.catalog) <> "roAssociativeArray"
        m.grid.content = root
        m.grid.visible = false
        return
    end if

    if m.activeCollection = "search"
        items = searchCatalogItems(m.searchInput.text)
    else
        if not m.catalog.DoesExist(m.activeCollection)
            m.grid.content = root
            m.grid.visible = false
            m.hint.text = "A seção selecionada não está disponível no catálogo."
            return
        end if

        items = m.catalog[m.activeCollection]
        if type(items) <> "roArray"
            m.grid.content = root
            m.grid.visible = false
            m.hint.text = "A lista desta seção está inválida."
            return
        end if
    end if

    for each item in items
        if type(item) <> "roAssociativeArray" then continue for
        if not item.DoesExist("title") then continue for
        if type(item.title) <> "String" then continue for

        card = root.createChild("ContentNode")
        card.title = item.title
        card.hdPosterUrl = catalogFieldText(item, "image")
        m.displayItems.Push(item)
    end for

    m.grid.content = root
    m.grid.visible = (m.displayItems.count() > 0)
    if m.displayItems.count() = 0
        if m.activeCollection = "search" and Trim(m.searchInput.text) = ""
            m.hint.text = "Digite um título para pesquisar."
        else if m.catalogTask.itemCount = 0
            m.hint.text = "Catálogo remoto vazio: nenhum item cadastrado."
        else if m.activeCollection = "search"
            m.hint.text = "Nenhum resultado para esta pesquisa."
        else
            m.hint.text = "Nenhum título cadastrado nesta seção."
        end if
        return
    end if

    m.hint.text = "Use as setas para navegar e OK para selecionar."
    showCatalogItem(0)
end sub

sub onCatalogItemFocused()
    index = m.grid.itemFocused
    if type(index) <> "Integer" and type(index) <> "LongInteger" then return
    showCatalogItem(index)
end sub

sub onCatalogItemSelected()
    index = m.grid.itemSelected
    if type(index) <> "Integer" and type(index) <> "LongInteger" then return
    openDetails(index)
end sub

sub openDetails(index as Integer)
    if index < 0 or index >= m.displayItems.count() then return
    item = m.displayItems[index]
    m.currentItem = item
    m.detailOpen = true
    m.detailMode = "actions"

    m.detailViewTitle.text = catalogFieldText(item, "title")
    m.detailViewDescription.text = catalogFieldText(item, "description")
    if m.detailViewDescription.text = "" then m.detailViewDescription.text = "Descrição não fornecida."

    meta = catalogFieldText(item, "category")
    year = catalogFieldText(item, "year")
    if year <> ""
        if meta <> "" then meta = meta + "  •  "
        meta = meta + year
    end if
    m.detailViewMeta.text = meta

    posterUrl = catalogFieldText(item, "image")
    m.detailPoster.uri = posterUrl
    m.detailPoster.visible = (posterUrl <> "")
    m.detailPosterFallback.visible = (posterUrl = "")

    m.playbackSources = getPlayableSources(item)
    if m.playbackSources.count() = 0
        m.detailNotice.text = "Não há fontes HTTPS em formato compatível cadastradas para este conteúdo."
    else
        m.detailNotice.text = ""
    end if

    actions = CreateObject("roSGNode", "ContentNode")
    watch = actions.createChild("ContentNode")
    watch.title = "Assistir"
    back = actions.createChild("ContentNode")
    back.title = "Voltar à lista"
    m.detailActions.content = actions

    m.detailView.visible = true
    m.focusArea = "details"
    m.detailActions.setFocus(true)
end sub

function getPlayableSources(item as Object) as Object
    result = []
    if type(item) <> "roAssociativeArray" then return result
    if not item.DoesExist("sources") then return result
    if type(item.sources) <> "roArray" then return result

    for each source in item.sources
        if type(source) <> "roAssociativeArray" then continue for
        if not source.DoesExist("url") then continue for
        if not source.DoesExist("format") then continue for
        if type(source.url) <> "String" then continue for
        if type(source.format) <> "String" then continue for

        sourceUrl = Trim(source.url)
        streamFormat = LCase(Trim(source.format))
        if not isSupportedStreamUrl(sourceUrl) then continue for
        if streamFormat <> "hls" and streamFormat <> "mp4" and streamFormat <> "dash" and streamFormat <> "ism"
            continue for
        end if
        result.Push({
            url: sourceUrl,
            format: streamFormat,
            label: catalogFieldText(source, "label")
        })
    end for
    return result
end function

function isSupportedStreamUrl(value as String) as Boolean
    if value = "" or value <> Trim(value) then return false
    if LCase(Left(value, 8)) <> "https://" then return false
    if Len(value) <= 8 then return false
    for index = 1 to Len(value)
        characterCode = Asc(Mid(value, index, 1))
        if characterCode < 33 or characterCode > 126 then return false
    end for
    return true
end function

sub onDetailActionSelected()
    index = m.detailActions.itemSelected
    if type(index) <> "Integer" and type(index) <> "LongInteger" then return

    if m.detailMode = "actions"
        if index = 0 then
            playSelectedContent()
        else if index = 1
            closeDetails()
        end if
    else if m.detailMode = "sources"
        if index >= 0 and index < m.playbackSources.count()
            startPlayback(m.playbackSources[index])
        else
            restoreDetailActions("Assistir", "Voltar à lista")
        end if
    end if
end sub

sub playSelectedContent()
    if m.playbackSources.count() = 0
        m.detailNotice.text = "Reprodução indisponível: nenhuma fonte compatível foi fornecida."
        return
    end if

    if m.playbackSources.count() = 1
        startPlayback(m.playbackSources[0])
        return
    end if

    sourceOptions = CreateObject("roSGNode", "ContentNode")
    for index = 0 to m.playbackSources.count() - 1
        source = m.playbackSources[index]
        option = sourceOptions.createChild("ContentNode")
        label = source.label
        if label = "" then label = "Fonte " + Str(index + 1).Trim()
        option.title = label + " (" + UCase(source.format) + ")"
    end for
    cancel = sourceOptions.createChild("ContentNode")
    cancel.title = "Voltar"
    m.detailActions.content = sourceOptions
    m.detailMode = "sources"
end sub

sub restoreDetailActions(firstLabel as String, secondLabel as String)
    actions = CreateObject("roSGNode", "ContentNode")
    first = actions.createChild("ContentNode")
    first.title = firstLabel
    second = actions.createChild("ContentNode")
    second.title = secondLabel
    m.detailActions.content = actions
    m.detailMode = "actions"
    m.detailActions.setFocus(true)
end sub

sub startPlayback(source as Object)
    if type(source) <> "roAssociativeArray" then return
    if not source.DoesExist("url") then return
    if not source.DoesExist("format") then return
    if type(source.url) <> "String" then return
    if type(source.format) <> "String" then return
    if not isSupportedStreamUrl(source.url) then return
    streamFormat = LCase(source.format)
    if streamFormat <> "hls" and streamFormat <> "mp4" and streamFormat <> "dash" and streamFormat <> "ism"
        return
    end if

    m.detailView.visible = false
    m.video.visible = true
    m.video.enableUI = true

    videoContent = CreateObject("roSGNode", "ContentNode")
    videoContent.title = catalogFieldText(m.currentItem, "title")
    videoContent.description = catalogFieldText(m.currentItem, "description")
    videoContent.url = source.url
    videoContent.streamFormat = streamFormat
    m.video.content = videoContent
    m.video.control = "play"
    m.focusArea = "player"
    m.video.setFocus(true)
end sub

sub onVideoStateChanged()
    if m.video.state = "error"
        m.video.control = "stop"
        m.video.visible = false
        m.detailView.visible = true
        m.detailNotice.text = "Falha ao reproduzir a fonte fornecida. Verifique a disponibilidade e o formato."
        m.focusArea = "details"
        m.detailActions.setFocus(true)
    else if m.video.state = "finished"
        m.video.visible = false
        m.currentItem = invalid
        m.detailView.visible = false
        m.focusArea = "grid"
        m.grid.setFocus(true)
    end if
end sub

sub closeDetails()
    m.detailView.visible = false
    m.detailOpen = false
    m.detailMode = "actions"
    m.currentItem = invalid
    m.playbackSources = []
    m.focusArea = "grid"
    m.grid.setFocus(true)
end sub

sub showCatalogItem(index as Integer)
    if index < 0 or index >= m.displayItems.count() then return
    item = m.displayItems[index]

    m.detailsTitle.text = catalogFieldText(item, "title")
    m.detailsDescription.text = catalogFieldText(item, "description")
    if m.detailsDescription.text = "" then m.detailsDescription.text = "Descrição não fornecida."

    meta = catalogFieldText(item, "category")
    year = catalogFieldText(item, "year")
    if year <> ""
        if meta <> "" then meta = meta + "  •  "
        meta = meta + year
    end if
    m.detailsMeta.text = meta
end sub

function catalogFieldText(item as Object, fieldName as String) as String
    if type(item) <> "roAssociativeArray" then return ""
    if not item.DoesExist(fieldName) then return ""

    value = item[fieldName]
    if type(value) = "String" then return value
    if type(value) = "Integer" or type(value) = "LongInteger" then return Str(value).Trim()
    return ""
end function

sub clearDetails()
    m.detailsTitle.text = ""
    m.detailsMeta.text = ""
    m.detailsDescription.text = ""
end sub

sub showMessage(title, body)
    dialog = CreateObject("roSGNode", "Dialog")
    dialog.title = title
    dialog.message = body
    dialog.buttons = ["Voltar"]
    m.top.dialog = dialog
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if key = "back"
        if m.focusArea = "search"
            m.searchInput.visible = false
            m.menu.setFocus(true)
            m.focusArea = "menu"
            return true
        else if m.focusArea = "player"
            m.video.control = "stop"
            m.video.visible = false
            m.detailView.visible = true
            m.focusArea = "details"
            m.detailActions.setFocus(true)
            return true
        else if m.focusArea = "details"
            if m.detailMode = "sources"
                restoreDetailActions("Assistir", "Voltar à lista")
            else
                closeDetails()
            end if
            return true
        else if m.focusArea = "grid"
            m.menu.setFocus(true)
            m.focusArea = "menu"
            return true
        end if
    end if

    if key = "left" and m.focusArea = "grid"
        index = m.grid.itemFocused
        if type(index) = "Integer" or type(index) = "LongInteger"
            if index >= 0 and index mod 5 = 0
                m.menu.setFocus(true)
                m.focusArea = "menu"
                return true
            end if
        end if
    end if

    if key = "right" and m.focusArea = "menu" and m.grid.visible
        m.grid.setFocus(true)
        m.focusArea = "grid"
        return true
    end if

    if key = "down" and m.focusArea = "search" and m.grid.visible
        m.grid.setFocus(true)
        m.focusArea = "grid"
        return true
    end if

    return false
end function
