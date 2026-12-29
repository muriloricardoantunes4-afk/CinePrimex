sub init()
    m.poster = m.top.findNode("poster")
    m.title = m.top.findNode("title")
    m.posterFallback = m.top.findNode("posterFallback")
    m.posterFallbackLabel = m.top.findNode("posterFallbackLabel")
end sub

sub renderItem()
    item = m.top.itemContent
    if item = invalid then return

    m.title.text = item.title
    posterUrl = item.hdPosterUrl
    if type(posterUrl) <> "String" then posterUrl = ""
    m.poster.uri = posterUrl
    m.posterFallback.visible = (posterUrl = "")
    m.posterFallbackLabel.visible = (posterUrl = "")
end sub
