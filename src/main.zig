const rl = @import("raylib");
const math = @import("std").math;

const screen_width = 800;
const screen_height = 600;

const Shield = struct {
    body: rl.Rectangle = .{
        .x = 0,
        .y = 450,
        .width = 80,
        .height = 60,
    },
    health: u8 = 10,

    pub const count = 4;

    pub const offset_x = 150;
    pub const spacing_x = 150;
};

const Enemy = struct {
    body: rl.Rectangle = .{
        .x = 0,
        .y = 0,
        .width = 40,
        .height = 30,
    },

    pub const count_x = 11;
    pub const count_y = 5;

    pub const offset_x = 100;
    pub const offset_y = 50;
    pub const spacing_x = 60;
    pub const spacing_y = 40;
};

pub fn main() void {
    rl.setTraceLogLevel(rl.TraceLogLevel.err);

    rl.setConfigFlags(.{ .vsync_hint = true });

    rl.initWindow(screen_width, screen_height, "zig invaders");
    defer rl.closeWindow();

    rl.setTargetFPS(500);

    var player: rl.Rectangle = .{
        .x = 0,
        .y = screen_height - 60,
        .width = 50,
        .height = 30,
    };

    var player_bullet_buf = [_]rl.Rectangle{.{
        .x = 0,
        .y = 0,
        .width = 4,
        .height = 10,
    }} ** 10;

    var player_bullets: []rl.Rectangle = &player_bullet_buf;
    player_bullets.len = 0;

    var shield_buf = [_]Shield{.{}} ** Shield.count;
    var shields: []Shield = &shield_buf;

    var enemy_buf = [_]Enemy{.{}} ** (Enemy.count_x * Enemy.count_y);
    const enemies: []Enemy = &enemy_buf;

    player.x = screen_width / 2 - player.width / 2;

    for (shields, 0..) |*shield, idx| {
        shield.body.x = @floatFromInt(Shield.offset_x + (idx * Shield.spacing_x));
    }

    for (0..Enemy.count_y) |y| {
        for (0..Enemy.count_x) |x| {
            const enemy = &enemies[(y * Enemy.count_x) + x];

            enemy.body.x = @floatFromInt(Enemy.offset_x + (x * Enemy.spacing_x));
            enemy.body.y = @floatFromInt(Enemy.offset_y + (y * Enemy.spacing_y));
        }
    }

    while (!rl.windowShouldClose()) {
        const dt = rl.getFrameTime();

        var player_vel: f32 = 0;

        if (rl.isKeyDown(rl.KeyboardKey.right) or rl.isKeyDown(rl.KeyboardKey.d)) {
            player_vel += 250;
        }

        if (rl.isKeyDown(rl.KeyboardKey.left) or rl.isKeyDown(rl.KeyboardKey.a)) {
            player_vel -= 250;
        }

        player.x += player_vel * dt;

        player.x = math.clamp(player.x, 0, screen_width - player.width);

        if (rl.isKeyPressed(rl.KeyboardKey.space) and player_bullets.len < player_bullet_buf.len) {
            player_bullets.len += 1;

            const bullet = &player_bullets[player_bullets.len - 1];

            bullet.x = player.x + (player.width / 2 - bullet.width / 2);
            bullet.y = player.y;
		}

        var idx: u8 = 0;
        while (idx < player_bullets.len) : (idx +%= 1) {
            const bullet = &player_bullets[idx];

            bullet.y -= 750 * dt;

            if (bullet.y > shield_buf[0].body.y) {
				var idx2: u8 = 0;
                while (idx2 < shields.len) : (idx2 +%= 1) { 
					const shield = &shields[idx2];

                    if (!rl.checkCollisionRecs(bullet.*, shield.body)) continue;

					shield.health -= 1;

                    sliceRemoveSB(rl.Rectangle, &player_bullets, idx);
                    idx -%= 1;

					if (shield.health == 0) {
						sliceRemoveSB(Shield, &shields, idx2);
						idx2 -%= 1;
					}
                }
            } else if (bullet.y < 0) {
				sliceRemoveSB(rl.Rectangle, &player_bullets, idx);
				idx -%= 1;
			}
        }

        rl.beginDrawing();
        {
            rl.clearBackground(rl.Color.black);

            for (player_bullets) |bullet| {
                rl.drawRectangleRec(bullet, rl.Color.red);
            }

            for (enemies) |enemy| {
                rl.drawRectangleRec(enemy.body, rl.Color.green);
            }

            for (shields) |shield| {
                rl.drawRectangleRec(shield.body, .{
                    .r = 0,
                    .g = 255,
                    .b = 255,
                    .a = shield.health * 25,
                });
            }

            rl.drawRectangleRec(player, rl.Color.blue);
        }
        rl.endDrawing();
    }
}

fn sliceRemoveSB(comptime T: type, sl: *[]T, idx: usize) void {
    if (idx >= sl.len) @panic("go use rust");

    sl.*[idx] = sl.*[sl.len - 1];

    sl.len -= 1;

    return;
}
