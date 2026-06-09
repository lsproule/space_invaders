
main: main.zig
	zig build-exe main.zig  -lraylib -lGL -lm -lpthread -ldl -lrt -lX11
