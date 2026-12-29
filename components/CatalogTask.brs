sub init()
    m.top.functionName = "fetchCatalog"
end sub

sub fetchCatalog()
    m.top.errorMessage = ""
    m.top.itemCount = 0
    m.top.duplicateCount = 0

    configText = ReadAsciiFile("pkg:/config.json")
    if configText = invalid
        setCatalogError("Não foi possível ler config.json.")
        return
    end if
    if type(configText) <> "String"
        setCatalogError("config.json inválido: conteúdo de texto esperado.")
        return
    end if
    if Trim(configText) = ""
        setCatalogError("Não foi possível ler config.json.")
        return
    end if

    config = ParseJson(configText)
    if type(config) <> "roAssociativeArray"
        setCatalogError("config.json inválido: esperado um objeto JSON.")
        return
    end if
    if not config.DoesExist("catalogUrl")
        setCatalogError("config.json inválido: catalogUrl é obrigatório.")
        return
    end if
    if type(config.catalogUrl) <> "String"
        setCatalogError("config.json inválido: catalogUrl deve ser uma string.")
        return
    end if

    catalogUrl = Trim(config.catalogUrl)
    if catalogUrl = ""
        setCatalogError("URL do catálogo vazia. Configure catalogUrl em config.json.")
        return
    end if
    if not isHttpsUrl(catalogUrl)
        setCatalogError("URL do catálogo inválida: informe uma URL HTTPS.")
        return
    end if

    transfer = CreateObject("roUrlTransfer")
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.SetUrl(catalogUrl)
    transfer.SetMinimumTransferRate(1, 30)
    responseText = transfer.GetToString()
    responseCode = transfer.GetResponseCode()

    if responseCode <= 0
        setCatalogError("Falha de conexão ao catálogo. Verifique a conexão com a internet e a URL.")
        return
    end if
    if responseCode < 200 or responseCode >= 300
        setCatalogError("Falha ao buscar o catálogo (HTTP " + Str(responseCode).Trim() + ").")
        return
    end if
    if responseText = invalid
        setCatalogError("A resposta do catálogo está vazia.")
        return
    end if
    if type(responseText) <> "String"
        setCatalogError("Resposta inválida do catálogo: conteúdo de texto esperado.")
        return
    end if
    if Trim(responseText) = ""
        setCatalogError("A resposta do catálogo está vazia.")
        return
    end if

    parsedCatalog = ParseJson(responseText)
    if type(parsedCatalog) <> "roAssociativeArray"
        setCatalogError("JSON do catálogo inválido: a raiz deve ser um objeto.")
        return
    end if

    cleanCatalog = {
        movies: [],
        series: [],
        animes: [],
        liveTv: []
    }
    seenIds = {}
    collectionNames = ["movies", "series", "animes", "liveTv"]

    for each collectionName in collectionNames
        if not parsedCatalog.DoesExist(collectionName)
            setCatalogError("JSON do catálogo inválido: falta a coleção " + collectionName + ".")
            return
        end if
        normalizedItems = validateCollection(parsedCatalog[collectionName], collectionName, seenIds)
        if normalizedItems = invalid then return
        cleanCatalog[collectionName] = normalizedItems
    end for

    m.top.catalogData = cleanCatalog
end sub

function validateCollection(items as Dynamic, collectionName as String, seenIds as Object) as Dynamic
    if type(items) <> "roArray"
        setCatalogError("JSON do catálogo inválido: " + collectionName + " deve ser uma lista.")
        return invalid
    end if

    normalizedItems = []
    itemNumber = 0
    for each sourceItem in items
        itemNumber = itemNumber + 1
        itemLocation = collectionName + "[" + Str(itemNumber).Trim() + "]"
        if type(sourceItem) <> "roAssociativeArray"
            setCatalogError("Item inválido em " + itemLocation + ": esperado um objeto.")
            return invalid
        end if
        if not sourceItem.DoesExist("id")
            setCatalogError("Item inválido em " + itemLocation + ": id é obrigatório.")
            return invalid
        end if
        if type(sourceItem.id) <> "String"
            setCatalogError("Item inválido em " + itemLocation + ": id deve ser texto.")
            return invalid
        end if
        if Trim(sourceItem.id) = ""
            setCatalogError("Item inválido em " + itemLocation + ": id é obrigatório.")
            return invalid
        end if
        if not sourceItem.DoesExist("title")
            setCatalogError("Item inválido em " + itemLocation + ": title é obrigatório.")
            return invalid
        end if
        if type(sourceItem.title) <> "String"
            setCatalogError("Item inválido em " + itemLocation + ": title deve ser texto.")
            return invalid
        end if
        if Trim(sourceItem.title) = ""
            setCatalogError("Item inválido em " + itemLocation + ": title é obrigatório.")
            return invalid
        end if
        if not validOptionalString(sourceItem, "description")
            setCatalogError("Item inválido em " + itemLocation + ": description deve ser texto.")
            return invalid
        end if
        if not validOptionalString(sourceItem, "category")
            setCatalogError("Item inválido em " + itemLocation + ": category deve ser texto.")
            return invalid
        end if
        if not validOptionalString(sourceItem, "image")
            setCatalogError("Item inválido em " + itemLocation + ": image deve ser texto.")
            return invalid
        end if
        imageUrl = optionalString(sourceItem, "image")
        if imageUrl <> "" and not isHttpsUrl(imageUrl)
            setCatalogError("Item inválido em " + itemLocation + ": image deve usar HTTPS.")
            return invalid
        end if
        if not validYear(sourceItem)
            setCatalogError("Item inválido em " + itemLocation + ": year deve ser texto ou inteiro.")
            return invalid
        end if

        if not sourceItem.DoesExist("sources")
            setCatalogError("Item inválido em " + itemLocation + ": sources deve ser uma lista.")
            return invalid
        end if
        if type(sourceItem.sources) <> "roArray"
            setCatalogError("Item inválido em " + itemLocation + ": sources deve ser uma lista.")
            return invalid
        end if
        normalizedSources = validateSources(sourceItem.sources, itemLocation)
        if normalizedSources = invalid then return invalid

        itemId = Trim(sourceItem.id)
        idKey = LCase(itemId)
        if seenIds.DoesExist(idKey)
            m.top.duplicateCount = m.top.duplicateCount + 1
        else
            seenIds[idKey] = true
            normalizedItem = {
                id: itemId,
                title: Trim(sourceItem.title),
                description: optionalString(sourceItem, "description"),
                image: imageUrl,
                category: optionalString(sourceItem, "category"),
                sources: normalizedSources
            }
            if sourceItem.DoesExist("year") then normalizedItem.year = sourceItem.year
            normalizedItems.Push(normalizedItem)
            m.top.itemCount = m.top.itemCount + 1
        end if
    end for
    return normalizedItems
end function

function validateSources(sources as Object, itemLocation as String) as Dynamic
    normalizedSources = []
    sourceNumber = 0
    for each source in sources
        sourceNumber = sourceNumber + 1
        sourceLocation = itemLocation + ".sources[" + Str(sourceNumber).Trim() + "]"
        if type(source) <> "roAssociativeArray"
            setCatalogError("Fonte inválida em " + sourceLocation + ": esperado um objeto.")
            return invalid
        end if
        if not source.DoesExist("url")
            setCatalogError("Fonte inválida em " + sourceLocation + ": url HTTPS é obrigatória.")
            return invalid
        end if
        if type(source.url) <> "String"
            setCatalogError("Fonte inválida em " + sourceLocation + ": url deve ser texto.")
            return invalid
        end if
        if not isHttpsUrl(source.url)
            setCatalogError("Fonte inválida em " + sourceLocation + ": url HTTPS é obrigatória.")
            return invalid
        end if
        if not source.DoesExist("format")
            setCatalogError("Fonte inválida em " + sourceLocation + ": format é obrigatório.")
            return invalid
        end if
        if type(source.format) <> "String"
            setCatalogError("Fonte inválida em " + sourceLocation + ": format deve ser texto.")
            return invalid
        end if
        if Trim(source.format) = ""
            setCatalogError("Fonte inválida em " + sourceLocation + ": format é obrigatório.")
            return invalid
        end if
        if not validOptionalString(source, "label")
            setCatalogError("Fonte inválida em " + sourceLocation + ": label deve ser texto.")
            return invalid
        end if

        normalizedSource = {
            url: Trim(source.url),
            format: LCase(Trim(source.format))
        }
        if source.DoesExist("label") then normalizedSource.label = Trim(source.label)
        normalizedSources.Push(normalizedSource)
    end for
    return normalizedSources
end function

function validOptionalString(item as Object, fieldName as String) as Boolean
    if not item.DoesExist(fieldName) then return true
    return type(item[fieldName]) = "String"
end function

function optionalString(item as Object, fieldName as String) as String
    if not item.DoesExist(fieldName) then return ""
    if type(item[fieldName]) <> "String" then return ""
    return Trim(item[fieldName])
end function

function validYear(item as Object) as Boolean
    if not item.DoesExist("year") then return true
    yearValue = item.year
    return type(yearValue) = "String" or type(yearValue) = "Integer" or type(yearValue) = "LongInteger"
end function

function isHttpsUrl(value as Dynamic) as Boolean
    if type(value) <> "String" then return false
    if value = "" then return false
    if value <> Trim(value) then return false
    if LCase(Left(value, 8)) <> "https://" then return false

    url = Mid(value, 9)
    if url = "" then return false

    for index = 1 to Len(url)
        characterCode = Asc(Mid(url, index, 1))
        if characterCode < 33 or characterCode > 126 then return false
    end for

    authorityEnd = Len(url) + 1
    for each delimiter in ["/", "?", "#"]
        delimiterPosition = Instr(1, url, delimiter)
        if delimiterPosition > 0
            if delimiterPosition < authorityEnd then authorityEnd = delimiterPosition
        end if
    end for

    authority = Left(url, authorityEnd - 1)
    if authority = "" then return false
    if Instr(1, authority, "@") > 0 then return false

    host = authority
    portPosition = Instr(1, authority, ":")
    if portPosition > 0
        if Instr(portPosition + 1, authority, ":") > 0 then return false

        host = Left(authority, portPosition - 1)
        port = Mid(authority, portPosition + 1)
        if Len(port) = 0 or Len(port) > 5 then return false

        portValue = 0
        for index = 1 to Len(port)
            digitCode = Asc(Mid(port, index, 1))
            if digitCode < 48 or digitCode > 57 then return false
            portValue = portValue * 10 + digitCode - 48
        end for
        if portValue < 1 or portValue > 65535 then return false
    end if

    if host = "" then return false
    hostLength = Len(host)
    if Right(host, 1) = "."
        host = Left(host, hostLength - 1)
        hostLength = Len(host)
        if hostLength = 0 then return false
    end if
    if hostLength > 253 then return false

    labelStart = 1
    for index = 1 to hostLength + 1
        isSeparator = false
        if index > hostLength
            isSeparator = true
        else
            character = Mid(host, index, 1)
            if character = "."
                isSeparator = true
            else
                characterCode = Asc(character)
                isLetter = (characterCode >= 65 and characterCode <= 90) or (characterCode >= 97 and characterCode <= 122)
                isDigit = characterCode >= 48 and characterCode <= 57
                if not isLetter and not isDigit and characterCode <> 45 then return false
            end if
        end if

        if isSeparator
            labelLength = index - labelStart
            if labelLength < 1 or labelLength > 63 then return false

            firstCode = Asc(Mid(host, labelStart, 1))
            lastCode = Asc(Mid(host, index - 1, 1))
            if firstCode = 45 or lastCode = 45 then return false

            labelStart = index + 1
        end if
    end for

    return true
end function

sub setCatalogError(message as String)
    m.top.errorMessage = message
end sub
