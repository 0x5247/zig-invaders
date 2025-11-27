const rl = @import("raylib");

pub fn main() void {
	rl.setTraceLogLevel(rl.TraceLogLevel.err);

	rl.setConfigFlags(.{ .vsync_hint = true });

	rl.initWindow(640, 640, "zig invaders");
	defer rl.closeWindow();

	rl.setTargetFPS(500);

	while (!rl.windowShouldClose()) {
		rl.beginDrawing();
		{
			rl.clearBackground(rl.Color.black);
			rl.drawText("Test", 4, 4, 100, rl.Color.green);
		}
		rl.endDrawing();
	}
}
