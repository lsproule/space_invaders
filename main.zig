const raylib = @cImport({
    @cInclude("raylib.h");
});
const std = @import("std");

const alloc = std.heap.page_allocator;
const ArrayList = std.ArrayList;

const Rectangle = struct {
    x: c_int,
    y: c_int,
    width: c_int,
    height: c_int,
    pub fn intersects(self: Rectangle, other: Rectangle) bool {
        if (self.x < other.x + other.width and
            self.x + self.width > other.x and
            self.y < other.y + other.height and
            self.y + self.height > other.y)
        {
            return true;
        }
        return false;
    }
};

const Bullet = struct {
    rect: Rectangle,
    velocity: c_int,
    pub fn update(self: *Bullet) void {
        self.rect.y -= self.velocity;
    }
};

const Bullets = struct {
    bullets: ArrayList(Bullet),
    pub fn append(self: *Bullets, bullet: Bullet) !void {
        try self.bullets.append(alloc, bullet);
    }

    pub fn update(self: *Bullets) void {
        var i: usize = 0;

        while (i < self.bullets.items.len) {
            var bullet = &self.bullets.items[i];

            bullet.update();

            if (bullet.rect.y + bullet.rect.height < 0 or
                bullet.rect.y > 600)
            {
                _ = self.bullets.swapRemove(i);
                // don't increment i
            } else {
                i += 1;
            }
        }
    }

    pub fn checkCollisions(self: *Bullets, targets: []Rectangle) []Rectangle{
        var i: usize = 0;

        var hitTargets = ArrayList(Rectangle).init(alloc);

        while (i < self.bullets.items.len) {
            var bullet = &self.bullets.items[i];
            var hit = false;

            for (targets) |target| {
                if (bullet.rect.intersects(target)) {
                    hit = true;
                    _ = self.bullets.swapRemove(i);
                    hitTargets.append(alloc, target) catch {};
                    break;
                }
            }

            if (hit) {
                _ = self.bullets.swapRemove(i);
            } else {
                i += 1;
            }
        }
        return hitTargets.items; 

    }


    pub fn draw(self: *Bullets) void {
        for (self.bullets.items) |bullet| {
            raylib.DrawRectangle(bullet.rect.x, bullet.rect.y, bullet.rect.width, bullet.rect.height, raylib.YELLOW);
        }
    }
};

const barrier_width = 80;
const barrier_height = 20;



const Barrier = struct {
    x: c_int,
    y: c_int,
    width: c_int,
    height: c_int,
    hitPoints: c_int,
    pub fn takeDamage(self: *Barrier) void {
        if (self.hitPoints > 0) {
            self.hitPoints -= 1;
        }
    }
    pub fn isDestroyed(self: Barrier) bool {
        return self.hitPoints <= 0;
    }
    pub fn getColor(self: Barrier) raylib.Color {
        switch (self.hitPoints) {
            3 => return raylib.GRAY,
            2 => return raylib.DARKGRAY,
            1 => return raylib.LIGHTGRAY,
            else => return raylib.BLACK,
        }
    }
};
const Barriers = struct {
    barriers: ArrayList(Barrier),

    fn init(initialBarriers: []Barrier, count: usize) Barriers {
        var list = ArrayList(Barrier).init(alloc);
        for (initialBarriers[0..count]) |barrier| {
            list.append(alloc, barrier) catch {};
        }
        return Barriers{ .barriers = list };
    }
    fn removeDestroyed(self: *Barriers) void {
        var i: usize = 0;
        while (i < self.barriers.items.len) {
            if (self.barriers.items[i].isDestroyed()) {
                _ = self.barriers.swapRemove(i);
            } else {
                i += 1;
            }
        }
    }
    fn draw(self: *Barriers) void {
        for (self.barriers.items) |barrier| {
            const color = barrier.getColor();
            raylib.DrawRectangle(barrier.x, barrier.y, barrier.width, barrier.height, color);
        }
    }

};



const initial_barriers = [_]Barrier{
    .{ .x = 150, .y = 400, .width = barrier_width, .height = barrier_height, .hitPoints = 3 },
    .{ .x = 350, .y = 400, .width = barrier_width, .height = barrier_height, .hitPoints = 3 },
    .{ .x = 550, .y = 400, .width = barrier_width, .height = barrier_height, .hitPoints = 3 },
};



fn draw_player(player: Rectangle) void {
    const gun = Rectangle{ .x = player.x + @divFloor(player.width, 2) - 5, .y = player.y - 10, .width = 10, .height = 15 };

    raylib.DrawRectangle(player.x, player.y, player.width, player.height, raylib.GREEN);
    raylib.DrawRectangle(gun.x, gun.y, gun.width, gun.height, raylib.GREEN);
}

fn shoot(entity: Rectangle, velocity: c_int, bullets: *Bullets) void {
    const bullet = Bullet{
        .rect = Rectangle{
            .x = entity.x + @divFloor(entity.width, 2) - 5,
            .y = entity.y - 10,
            .width = 10,
            .height = 10,
        },
        .velocity = velocity,
    };
    bullets.append(bullet) catch {};
}

pub fn main() void {
    const screenWidth = 800;
    const screenHeight = 600;

    raylib.InitWindow(screenWidth, screenHeight, "Hello Raylib with Zig!");
    defer raylib.CloseWindow();

    raylib.SetTargetFPS(60);
    var player = Rectangle{ .x = 400, .y = 550, .width = 60, .height = 30 };

    var bullets: Bullets = .{ .bullets = .empty };
    //var aliens = [_]Rectangle{}; // Placeholder for aliens, implement as needed

    var timeSinceLastShot: f64 = 0;
    while (!raylib.WindowShouldClose()) {
        raylib.BeginDrawing();
        defer raylib.EndDrawing();

        const backgroundColor = raylib.Color{ .r = 30, .g = 30, .b = 30, .a = 255 };
        raylib.ClearBackground(backgroundColor);

        const barriers = Barriers.init(&initial_barriers, initial_barriers.len);

        barriers.draw();


        if (raylib.IsKeyDown(raylib.KEY_LEFT) and player.x > 0) {
            player.x -= 5;
        }

        if (raylib.IsKeyDown(raylib.KEY_RIGHT) and player.x < screenWidth - player.width) {
            player.x += 5;
        }

        if (raylib.IsKeyDown(raylib.KEY_SPACE)) {
            if (timeSinceLastShot >= 0.5) { // Limit shooting rate
                shoot(player, 10, &bullets);
                timeSinceLastShot = 0;
            }
        }
        timeSinceLastShot += raylib.GetFrameTime();

        bullets.update();
        bullets.draw();
         _ = bullets.checkCollisions(barriers);


        draw_player(player);
    }
}
