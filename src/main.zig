const rl = @import("raylib");
const math = @import("std").math;

const log = @import("std").log;

const screen_width = 800;
const screen_height = 600;

const player_width = 50;
const player_height = 30;
const player_bullet_cap = 10;

const shield_width = 80;
const shield_height = 60;
const shield_cap = 4;
const shield_offset_x = 150;
const shield_spacing_x = 150;

const enemy_width = 40;
const enemy_height = 30;
const enemy_bullet_cap = 20;
const enemy_cap_x = 11;
const enemy_cap_y = 5;
const enemy_cap = enemy_cap_x * enemy_cap_y;
const enemy_offset_x = 100;
const enemy_offset_y = 50;
const enemy_spacing_x = 60;
const enemy_spacing_y = 40;
const enemy_move_delay = 2;
const enemy_shoot_delay = 1;
const enemy_shoot_chance = 5;

const bullet_width = 4;
const bullet_height = 10;

const State = enum {
    menu,
    main,
    game_over,
};

pub fn main() void {
    rl.setTraceLogLevel(rl.TraceLogLevel.err);

    rl.setConfigFlags(.{ .vsync_hint = true });

    rl.initWindow(screen_width, screen_height, "zig invaders");
    defer rl.closeWindow();

    rl.setTargetFPS(500);

    var v2f_buf =
        [_]rl.Vector2{.{ .x = undefined, .y = undefined }} **
        (1 + player_bullet_cap + shield_cap + enemy_cap + enemy_bullet_cap);
    var v2f_idx: usize = 0;

    var u8_buf = [_]u8{undefined} ** shield_cap;

    var state: State = undefined;

    var player = &v2f_buf[v2f_idx];
    v2f_idx += 1;

    var player_bullets: []rl.Vector2 = v2f_buf[v2f_idx..][0..player_bullet_cap];
    v2f_idx += player_bullet_cap;

    var shields: []rl.Vector2 = v2f_buf[v2f_idx..][0..shield_cap];
    v2f_idx += shield_cap;

    var shields_health: []u8 = u8_buf[0..];

    var enemies: []rl.Vector2 = v2f_buf[v2f_idx..][0..enemy_cap];
    v2f_idx += enemy_cap;

    var enemy_bullets: []rl.Vector2 = v2f_buf[v2f_idx..][0..enemy_bullet_cap];
    v2f_idx += enemy_bullet_cap;

    var enemy_shoot_timer: f32 = undefined;
    var enemy_move_timer: f32 = undefined;
    var enemy_move_dir: f32 = undefined;

    var score: u16 = undefined;

    state = .menu;

    while (!rl.windowShouldClose()) {
        switch (state) {
            .menu => if (rl.isKeyPressed(rl.KeyboardKey.space)) {
                state = .main;

                score = 0;

                player.x = screen_width / 2 - player_width / 2;
                player.y = screen_height - 60;

                shields.len = shield_cap;
                shields_health.len = shield_cap;
                enemies.len = enemy_cap;

                player_bullets.len = 0;
                enemy_bullets.len = 0;

                for (shields, 0..) |*shield, i| {
                    shield.x = @floatFromInt(shield_offset_x + (i * shield_spacing_x));
                    shield.y = 450;

                    shields_health[i] = 10;
                }

                for (0..enemy_cap_y) |y| {
                    for (0..enemy_cap_x) |x| {
                        const enemy = &enemies[(y * enemy_cap_x) + x];

                        enemy.x = @floatFromInt(enemy_offset_x + (x * enemy_spacing_x));
                        enemy.y = @floatFromInt(enemy_offset_y + (y * enemy_spacing_y));
                    }
                }

                enemy_shoot_timer = 0;
                enemy_move_timer = 0;
                enemy_move_dir = 1;
            },
            .main => {
                const dt = rl.getFrameTime();

                var player_vel: f32 = 0;

                if (rl.isKeyDown(rl.KeyboardKey.right) or rl.isKeyDown(rl.KeyboardKey.d)) {
                    player_vel += 250;
                }

                if (rl.isKeyDown(rl.KeyboardKey.left) or rl.isKeyDown(rl.KeyboardKey.a)) {
                    player_vel -= 250;
                }

                player.x += player_vel * dt;

                player.x = math.clamp(player.x, 0, screen_width - player_width);

                if (player_bullets.len < player_bullet_cap and rl.isKeyPressed(rl.KeyboardKey.space)) {
                    player_bullets.len += 1;

                    const bullet = &player_bullets[player_bullets.len - 1];

                    bullet.x = player.x + (player_width / 2 - bullet_width / 2);
                    bullet.y = player.y;
                }

                var i: u8 = 0;
                while (i < player_bullets.len) : (i +%= 1) {
                    const bullet = &player_bullets[i];

                    bullet.y -= 500 * dt;

                    if (bullet.y > 450) {
                        var j: u8 = 0;
                        while (j < shields.len) : (j +%= 1) {
                            const shield = &shields[j];

                            if (!rl.checkCollisionRecs(
                                .{
                                    .x = bullet.x,
                                    .y = bullet.y,
                                    .width = bullet_width,
                                    .height = bullet_height,
                                },
                                .{
                                    .x = shield.x,
                                    .y = shield.y,
                                    .width = shield_width,
                                    .height = shield_height,
                                },
                            )) continue;

                            sliceRemoveSB(rl.Vector2, &player_bullets, i);
                            i -%= 1;

                            shields_health[j] -= 1;

                            if (shields_health[j] == 0) {
                                sliceRemoveSB(rl.Vector2, &shields, j);
                                sliceRemoveSB(u8, &shields_health, j);
                                j -%= 1;
                            }

                            break;
                        }
                    } else if (bullet.y < 0) {
                        sliceRemoveSB(rl.Vector2, &player_bullets, i);
                        i -%= 1;
                    } else {
                        var j: u8 = 0;
                        while (j < enemies.len) : (j +%= 1) {
                            const enemy = &enemies[j];

                            if (!rl.checkCollisionRecs(
                                .{
                                    .x = bullet.x,
                                    .y = bullet.y,
                                    .width = bullet_width,
                                    .height = bullet_height,
                                },
                                .{
                                    .x = enemy.x,
                                    .y = enemy.y,
                                    .width = enemy_width,
                                    .height = enemy_height,
                                },
                            )) continue;

                            sliceRemoveSB(rl.Vector2, &player_bullets, i);
                            i -%= 1;

                            sliceRemoveSB(rl.Vector2, &enemies, j);
                            j -%= 1;

                            score += 10;

                            if (enemies.len == 0) state = .game_over;
                            break;
                        }
                    }
                }

                enemy_shoot_timer += dt;
                if (enemy_bullets.len < enemy_bullet_cap and enemy_shoot_timer >= enemy_shoot_delay) {
                    enemy_shoot_timer = 0;

                    for (enemies) |enemy| {
                        if (enemy_bullets.len < enemy_bullet_cap and rl.getRandomValue(0, 100) < enemy_shoot_chance) {
                            enemy_bullets.len += 1;

                            const bullet = &enemy_bullets[enemy_bullets.len - 1];

                            bullet.x = enemy.x + (enemy_width / 2 - enemy_width / 2);
                            bullet.y = enemy.y + enemy_height;
                        }
                    }
                }

                i = 0;
                while (i < enemy_bullets.len) : (i +%= 1) {
                    const bullet = &enemy_bullets[i];

                    bullet.y += 500 * dt;

                    if (bullet.y > screen_height) {
                        sliceRemoveSB(rl.Vector2, &enemy_bullets, i);
                        i -%= 1;
                    } else if (bullet.y > 450) {
                        var j: u8 = 0;
                        while (j < shields.len) : (j +%= 1) {
                            const shield = &shields[j];

                            if (rl.checkCollisionRecs(
                                .{
                                    .x = bullet.x,
                                    .y = bullet.y,
                                    .width = bullet_width,
                                    .height = bullet_height,
                                },
                                .{
                                    .x = shield.x,
                                    .y = shield.y,
                                    .width = shield_width,
                                    .height = shield_height,
                                },
                            )) {
                                sliceRemoveSB(rl.Vector2, &enemy_bullets, i);
                                i -%= 1;

                                shields_health[j] -= 1;

                                if (shields_health[j] == 0) {
                                    sliceRemoveSB(rl.Vector2, &shields, j);
                                    sliceRemoveSB(u8, &shields_health, j);
                                    j -%= 1;
                                }

                                break;
                            } else if (rl.checkCollisionRecs(
                                .{
                                    .x = bullet.x,
                                    .y = bullet.y,
                                    .width = bullet_width,
                                    .height = bullet_height,
                                },
                                .{
                                    .x = player.x,
                                    .y = player.y,
                                    .width = player_width,
                                    .height = player_height,
                                },
                            )) {
                                state = .game_over;

                                break;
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

                        if (next_x < 0 or next_x + enemy_width > screen_width) {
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
            },
            .game_over => {
                if (rl.isKeyPressed(rl.KeyboardKey.space)) state = .menu;
            },
        }

        rl.beginDrawing();
        switch (state) {
            .menu => {
                rl.clearBackground(rl.Color.black);

                rl.drawText("ZIG INVADERS", 213, 220, 50, rl.Color.blue);
                rl.drawText("A minimal clone of space invaders written in zig", 161, 290, 20, rl.Color.white);
                rl.drawText("and no. no one is invading zig", 327, 330, 10, rl.Color.dark_gray);
                rl.drawText("Press SPACE to play or ESC to quit", 212, 360, 20, rl.Color.green);
            },
            .main => {
                rl.clearBackground(rl.Color.black);

                for (player_bullets) |bullet| {
                    rl.drawRectangleV(bullet, .{
                        .x = bullet_width,
                        .y = bullet_height,
                    }, rl.Color.red);
                }

                for (enemy_bullets) |bullet| {
                    rl.drawRectangleV(bullet, .{
                        .x = bullet_width,
                        .y = bullet_height,
                    }, rl.Color.yellow);
                }

                for (enemies) |enemy| {
                    rl.drawRectangleV(enemy, .{
                        .x = enemy_width,
                        .y = enemy_height,
                    }, rl.Color.green);
                }

                for (shields, 0..) |shield, i| {
                    rl.drawRectangleV(shield, .{
                        .x = shield_width,
                        .y = shield_height,
                    }, .{
                        .r = 0,
                        .g = 255,
                        .b = 255,
                        .a = shields_health[i] * 25,
                    });
                }

                rl.drawRectangleV(player.*, .{
                    .x = player_width,
                    .y = player_height,
                }, rl.Color.blue);

                rl.drawText(rl.textFormat("score: %hu", .{score}), 4, 4, 20, rl.Color.white);
            },
            .game_over => {
                rl.clearBackground(rl.Color.black);

                if (enemies.len == 0) {
                    rl.drawText("YOU WON!", 320, 250, 40, rl.Color.gold);
                } else {
                    rl.drawText("GAME OVER", 270, 250, 40, rl.Color.red);
                }

                rl.drawText(rl.textFormat("Final Score %hu", .{score}), 285, 310, 30, rl.Color.white);
                rl.drawText("Press SPACE to play again or ESC to quit", 180, 360, 20, rl.Color.green);
            },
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
