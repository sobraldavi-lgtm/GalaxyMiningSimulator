-- Consulta ao Roblox sobre os passes e produtos da Loja premium: preço para a loja e, no Studio,
-- conferência dos IDs de src/shared/Monetization.luau. Não concede nada.
local ProductInfo = {}

-- Resposta do MarketplaceService. Pode dar erro: quem chama decide o que mostrar.
function ProductInfo.get(id: number, infoType)
	local service = game:GetService("MarketplaceService")
	-- GetProductInfoAsync é a versão nova; GetProductInfo continua como alternativa.
	local known, method = pcall(function() return (service :: any).GetProductInfoAsync end)
	if known and method then return (service :: any):GetProductInfoAsync(id, infoType) end
	return service:GetProductInfo(id, infoType)
end

-- Confere o catálogo inteiro. ask(id, "GamePass" ou "Product") devolve os dados ou dá erro.
-- Devolve { { Item, Kind, Price, Name, Problem } } para cada item com ID; Problem = nil quando está certo.
function ProductInfo.check(catalog, ask)
	local owner = {} -- nome → chave, para achar IDs trocados entre si
	for _, list in ipairs({ catalog.GamePasses, catalog.Products }) do
		for _, item in ipairs(list) do owner[item.Name] = item.Key end
	end
	local results = {}
	for _, group in ipairs({ { catalog.GamePasses, "GamePass", "Product" }, { catalog.Products, "Product", "GamePass" } }) do
		local list, kind, other = group[1], group[2], group[3]
		for _, item in ipairs(list) do
			if item.Id <= 0 then continue end
			local result = { Item = item, Kind = kind }
			local ok, info = pcall(ask, item.Id, kind)
			if ok and type(info) == "table" then
				result.Price, result.Name = info.PriceInRobux, info.Name
				if owner[info.Name] and owner[info.Name] ~= item.Key then
					result.Problem = "este ID é de outro item, " .. info.Name
				elseif not info.PriceInRobux then
					result.Problem = "sem preço: ative a venda no Creator Hub"
				end
			else
				local swapped, found = pcall(ask, item.Id, other)
				if swapped and type(found) == "table" then
					result.Problem = kind == "Product" and "foi criado como passe, e precisa ser Developer Product" or "foi criado como produto, e precisa ser passe"
				else
					result.Problem = "o Roblox não respondeu por este ID"
				end
			end
			table.insert(results, result)
		end
	end
	return results
end

return ProductInfo
