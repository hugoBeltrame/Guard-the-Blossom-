--!strict
-- Un petit signal : quand(fn) pour écouter, emettre(...) pour prévenir.
local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable({} :: { ecouteurs: { [number]: (...any) -> () }, n: number }, Signal))

function Signal.nouveau(): Signal
	return setmetatable({ ecouteurs = {}, n = 0 }, Signal)
end

function Signal.quand(self: Signal, fn: (...any) -> ()): () -> ()
	self.n += 1
	local cle = self.n
	self.ecouteurs[cle] = fn
	return function()
		self.ecouteurs[cle] = nil
	end
end

function Signal.emettre(self: Signal, ...: any)
	for _, fn in table.clone(self.ecouteurs) do
		task.spawn(fn, ...)
	end
end

return Signal
