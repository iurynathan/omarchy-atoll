.pragma library
.import "IslandModel.js" as Model
.import "ExpandedModel.js" as Expanded

function cleanName(value) {
  return typeof value === "string" ? value.replace(/[\u0000-\u001f\u007f-\u009f]/g, " ").slice(0, 100).trim() : ""
}

function place(value) {
  const coordinates = Model.location(value)
  const name = value ? cleanName(value.name) : ""
  if (!coordinates || !name) return null
  return {
    name: name,
    admin1: cleanName(value.admin1),
    country: cleanName(value.country),
    latitude: coordinates.latitude,
    longitude: coordinates.longitude
  }
}

function label(place) {
  return place ? [place.name, place.admin1, place.country]
    .filter((part, index, parts) => part && parts.indexOf(part) === index).join(", ") : ""
}

function cityQuery(value) {
  const query = value.trim()
  return query.length >= 2 && !/^[0-9\s.,+°−-]+$/.test(query) ? query : ""
}

function searchUrl(query, count, language) {
  return "https://geocoding-api.open-meteo.com/v1/search?count=" + count
    + "&language=" + encodeURIComponent(language) + "&name=" + encodeURIComponent(query)
}

function matches(data, limit, requireZone) {
  return data && Array.isArray(data.results)
    ? data.results.slice(0, limit).map(item => {
      const result = place(item)
      if (result && requireZone) {
        if (!Expanded.validZone(item.timezone)) return null
        result.zone = item.timezone
      }
      return result
    }).filter(result => !!result) : []
}
