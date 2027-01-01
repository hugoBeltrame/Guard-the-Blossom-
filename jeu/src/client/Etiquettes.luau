--!strict
-- Le tag doré des joueurs VIP dans le chat.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
	local source = message.TextSource
	local j = source and Players:GetPlayerByUserId(source.UserId)
	if not j or not j:GetAttribute("Vip") then
		return nil
	end
	local p = Instance.new("TextChatMessageProperties")
	p.PrefixText = `<font color="#ffc33a"><b>[VIP]</b></font> {message.PrefixText}`
	return p
end

return nil
