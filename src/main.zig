const rl = @import("raylib");
const math = @import("std").math;

const log = @import("std").log;

const Shield = struct {
    body: rl.Rectangle = .{
        .x = undefined,
        .y = 450,
        .width = 80,
        .height = 60,
    },
    health: u8 = 10,
};

const screen_width = 800;
const screen_height = 600;

const shield_count = 4;
const shield_offset_x = 150;
const shield_spacing_x = 150;

const enemy_count_x = 11;
const enemy_count_y = 5;
const enemy_offset_x = 100;
const enemy_offset_y = 50;
const enemy_spacing_x = 60;
const enemy_spacing_y = 40;
const enemy_move_delay = 2;
const enemy_shoot_delay = 2;
const enemy_shoot_chance = 20;

pub fn main() void {
    rl.setTraceLogLevel(rl.TraceLogLevel.err);

    rl.setConfigFlags(.{ .vsync_hint = true });

    rl.initWindow(screen_width, screen_height, "zig invaders");
    defer rl.closeWindow();

    rl.setTargetFPS(500);

    var player: rl.Rectangle = .{
        .x = undefined,
        .y = screen_height - 60,
        .width = 50,
        .height = 30,
    };

    var shield_buf = [_]Shield{.{}} ** shield_count;
    var shields: []Shield = &shield_buf;

    var enemy_buf = [_]rl.Rectangle{.{
        .x = undefined,
        .y = undefined,
        .width = 40,
        .height = 30,
    }} ** (enemy_count_x * enemy_count_y);
    var enemies: []rl.Rectangle = &enemy_buf;

    var player_bullet_buf = [_]rl.Rectangle{.{
        .x = undefined,
        .y = undefined,
        .width = 4,
        .height = 10,
    }} ** 10;

    var player_bullets: []rl.Rectangle = &player_bullet_buf;

    var enemy_bullet_buf = [_]rl.Rectangle{.{
        .x = undefined,
        .y = undefined,
        .width = 4,
        .height = 10,
    }} ** 20;

    var enemy_bullets: []rl.Rectangle = &enemy_bullet_buf;

	var enemy_shoot_timer: f32 = undefined;
	var enemy_move_timer: f32 = undefined;
	var enemy_move_dir: f32 = undefined;

    player.x = screen_width / 2 - player.width / 2;

    for (shields, 0..) |*shield, idx| {
        shield.body.x = @floatFromInt(shield_offset_x + (idx * shield_spacing_x));
    }

    for (0..enemy_count_y) |y| {
        for (0..enemy_count_x) |x| {
            const enemy = &enemies[(y * enemy_count_x) + x];

            enemy.x = @floatFromInt(enemy_offset_x + (x * enemy_spacing_x));
            enemy.y = @floatFromInt(enemy_offset_y + (y * enemy_spacing_y));
        }
    }

    shields.len = shield_buf.len;
    enemies.len = enemy_buf.len;

    player_bullets.len = 0;
    enemy_bullets.len = 0;

	enemy_shoot_timer = 0;
	enemy_move_timer = 0;
	enemy_move_dir = 1;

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

        if (player_bullets.len < player_bullet_buf.len and rl.isKeyPressed(rl.KeyboardKey.space)) {
            player_bullets.len += 1;

            const bullet = &player_bullets[player_bullets.len - 1];

            bullet.x = player.x + (player.width / 2 - bullet.width / 2);
            bullet.y = player.y;
        }

        var i: u8 = 0;
        while (i < player_bullets.len) : (i +%= 1) {
            const bullet = &player_bullets[i];

            bullet.y -= 500 * dt;

            if (bullet.y > shield_buf[0].body.y) {
                var j: u8 = 0;
                while (j < shields.len) : (j +%= 1) {
                    const shield = &shields[j];

                    if (!rl.checkCollisionRecs(bullet.*, shield.body)) continue;

                    sliceRemoveSB(rl.Rectangle, &player_bullets, i);
                    i -%= 1;

                    shield.health -= 1;

                    if (shield.health == 0) {
                        sliceRemoveSB(Shield, &shields, j);
                        j -%= 1;
                    }
                }
            } else if (bullet.y < 0) {
                sliceRemoveSB(rl.Rectangle, &player_bullets, i);
                i -%= 1;
            } else {
                var j: u8 = 0;
                while (j < enemies.len) : (j +%= 1) {
                    const enemy = &enemies[j];

                    if (rl.checkCollisionRecs(bullet.*, enemy.*)) {
                        sliceRemoveSB(rl.Rectangle, &player_bullets, i);
                        i -%= 1;

                        sliceRemoveSB(rl.Rectangle, &enemies, j);
                        j -%= 1;
                    }
                }
            }
        }

		enemy_shoot_timer += dt;
		if (enemy_bullets.len < enemy_bullet_buf.len and enemy_shoot_timer >= enemy_shoot_delay) {
			enemy_shoot_timer = 0;

			for (enemies) |enemy| {
				if (enemy_bullets.len < enemy_bullet_buf.len and rl.getRandomValue(0, 100) < enemy_shoot_chance) {
					enemy_bullets.len += 1;

					const bullet = &enemy_bullets[enemy_bullets.len - 1];

					bullet.x = enemy.x + (enemy.width / 2 - enemy.width / 2);
					bullet.y = enemy.y + enemy.height;
				}
			}
		}

        i = 0;
        while (i < enemy_bullets.len) : (i +%= 1) {
            const bullet = &enemy_bullets[i];

            bullet.y += 500 * dt;

			if (bullet.y > screen_height) {
                sliceRemoveSB(rl.Rectangle, &enemy_bullets, i);
                i -%= 1;
			} else if (bullet.y > shield_buf[0].body.y) {
                var j: u8 = 0;
                while (j < shields.len) : (j +%= 1) {
                    const shield = &shields[j];

                    if (!rl.checkCollisionRecs(bullet.*, shield.body)) continue;

                    sliceRemoveSB(rl.Rectangle, &enemy_bullets, i);
                    i -%= 1;

                    shield.health -= 1;

                    if (shield.health == 0) {
                        sliceRemoveSB(Shield, &shields, j);
                        j -%= 1;
                    }
                }
			}
        }

		enemy_move_timer += dt;
		if (enemy_move_timer >= enemy_move_delay) {
			enemy_move_timer = 0;

			var hit_edge = false;
			for (enemies) |enemy| {
				const next_x = enemy.x + (5 * enemy_move_dir);

				if (next_x < 0 or next_x + enemy.width > screen_width) {
					hit_edge = true;
					break;
				}
			}

			if (!hit_edge) {
				for (enemies) |*enemy| {
					enemy.x += 5 * enemy_move_dir;
				}
			} else {
				enemy_move_dir *= -1;
				for (enemies) |*enemy| {
					enemy.y += 20;
				}
			}
		}

        rl.beginDrawing();
        {
            rl.clearBackground(rl.Color.black);

            for (player_bullets) |bullet| {
                rl.drawRectangleRec(bullet, rl.Color.red);
            }

            for (enemy_bullets) |bullet| {
                rl.drawRectangleRec(bullet, rl.Color.yellow);
            }

            for (enemies) |enemy| {
                rl.drawRectangleRec(enemy, rl.Color.green);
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
    if (idx >= sl.len) @panic("go use rust instead");

    sl.*[idx] = sl.*[sl.len - 1];

    sl.len -= 1;

    return;
}
