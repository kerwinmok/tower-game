-- Create("Frame", { Size = ... }, parent) makes an instance in one call.

return function(className, properties, parent)
	local instance = Instance.new(className)
	for name, value in properties do
		instance[name] = value
	end
	instance.Parent = parent
	return instance
end
