extends SceneTree
## Exercises real Snagback movement and hitboxes against a floor, wall and target.

const ENEMY := "res://Src/Enemies/Snagback/snagback.tscn"

enum Phase { NONE, WINDUP, CHARGE, IMPACT, RECOVERY }

var world: Node2D
var target_body: CharacterBody2D
var target_health: Node
var target_hurtbox: Area2D
var failures := 0
var checks := 0


func _initialize() -> void:
	verify.call_deferred()


func verify() -> void:
	world = Node2D.new()
	root.add_child(world)
	current_scene = world
	add_wall(Vector2(500, 520), Vector2(1800, 40))
	add_wall(Vector2(800, 260), Vector2(40, 480))
	var camera := Camera2D.new()
	camera.position = Vector2(450, 365)
	camera.zoom = Vector2(1.8, 1.8)
	world.add_child(camera)
	make_target()
	target_body.position.x = -1000.0
	var enemy: CharacterBody2D = spawn_enemy()
	await frames(3)
	check(enemy.health_component.max_health == 160, "Snagback has 160 base HP.")
	check(enemy.sprite.hframes == 4 and enemy.sprite.vframes == 4 and enemy.sprite.texture == enemy.charge_texture,
		"Snagback starts on the approved sixteen-frame charge sheet.")
	for _tick in range(48):
		if enemy.sprite.frame > 0:
			break
		await frames(1)
	check(enemy.sprite.frame > 0 and enemy.sprite.texture == enemy.charge_texture,
		"Ordinary movement animates on the charge sheet.")
	enemy.queue_free()
	await frames(2)
	target_body.position.x = 500.0
	enemy = spawn_enemy()
	await wait_for_phase(enemy, Phase.WINDUP)
	var brace_x: float = enemy.position.x
	check(not enemy.attack_hitbox.active, "The windup cannot deal charge damage.")
	await frames(12)
	check(absf(enemy.position.x - brace_x) < 1.0, "The brace stops horizontal movement.")
	await wait_for_phase(enemy, Phase.CHARGE)
	check(enemy.attack_hitbox.active and enemy.sprite.texture == enemy.charge_texture, "The charge enables its hitbox and animation.")
	for tick in 75:
		if target_health.current_health < 1000:
			break
		await frames(1)
	check(target_health.current_health == 970, "A charge deals exactly 30 damage through the real hitbox.")
	target_body.position.x = 60
	await frames(3)
	check(enemy.facing == 1 and enemy.velocity.x > 0, "Crossing behind a charging enemy cannot redirect it.")
	await capture("snagback-charge")
	await wait_for_phase(enemy, Phase.IMPACT)
	check(enemy.position.x < 700 and not enemy.attack_hitbox.active, "A solid wall stops the charge and disables damage.")
	check(enemy.sprite.texture == enemy.collision_texture and enemy.sprite.vframes == 2,
		"The wall impact selects its separate collision sheet.")
	check(not enemy._try_contact_hurtbox(target_hurtbox) and target_health.current_health == 970,
		"Wall-stunned Snagback has harmless body contact.")
	await frames(20)
	check(enemy.charge_phase == Phase.IMPACT, "The wall collision has a punishable stun window.")
	await capture("snagback-impact")
	var hit := DamageData.new()
	hit.amount = 10
	hit.knockback = Vector2(-150, -50)
	hit.hitstun = 0.3
	hit.hit_pause = 0.0
	hit.use_receiver_screen_shake_fallback = false
	check(enemy.hurtbox.receive_hit(hit) and enemy.health_component.current_health == 150,
		"The player can damage the enemy during its wall stun.")
	check(enemy.charge_phase == Phase.NONE and enemy.velocity.x < 0,
		"Hurt cancels the attack without erasing incoming knockback.")
	check(not enemy._try_contact_hurtbox(target_hurtbox) and not enemy.can_attack(),
		"Hitting a wall-stunned enemy cannot restore contact damage or shorten its punish window.")
	enemy.reset_for_save_point()
	check(enemy.health_component.current_health == 160 and enemy.charge_phase == Phase.NONE,
		"Save-point reset restores health and clears charge state.")
	enemy.queue_free()
	await frames(2)

	# With no wall in range, the charge must still finish and enter cooldown.
	target_body.position = Vector2(400, 500)
	enemy = spawn_enemy()
	enemy.start_facing = -1
	enemy.update_facing(-1)
	enemy.target = target_body
	enemy.state_machine.transition_to(&"Attack")
	await wait_for_phase(enemy, Phase.CHARGE)
	check(enemy.velocity.x < 0 and enemy.attack_hitbox.position.x < 0, "Left-facing charge mirrors movement and hitbox.")
	await wait_for_phase(enemy, Phase.RECOVERY)
	check(not enemy.attack_hitbox.active, "A missed charge expires with its damage disabled.")
	await frames(35)
	check(enemy.charge_phase == Phase.NONE and not enemy.can_attack(), "Miss recovery ends with an attack cooldown.")
	enemy.queue_free()
	await frames(2)

	target_body.position = Vector2(500, 500)
	enemy = spawn_enemy()
	await wait_for_phase(enemy, Phase.CHARGE)
	hit.amount = 10000
	check(enemy.hurtbox.receive_hit(hit), "Lethal damage is accepted during a charge.")
	check(enemy.is_dead and not enemy.attack_hitbox.active and enemy.charge_phase == Phase.NONE,
		"Death cancels the charge and disables its hitbox.")
	print("SNAGBACK: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func spawn_enemy() -> CharacterBody2D:
	var enemy := (load(ENEMY) as PackedScene).instantiate() as CharacterBody2D
	enemy.position = Vector2(200, 500)
	enemy.start_facing = 1
	world.add_child(enemy)
	return enemy


func make_target() -> void:
	target_body = CharacterBody2D.new()
	target_body.position = Vector2(500, 500)
	target_body.collision_layer = 1
	target_body.add_to_group("player")
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(30, 70)
	shape.position.y = -35
	target_body.add_child(shape)
	target_health = load("res://Src/Components/health_component.gd").new()
	target_health.name = "Health"
	target_body.add_child(target_health)
	target_hurtbox = load("res://Src/Components/hurtbox_component.gd").new()
	target_hurtbox.health_component_path = NodePath("../Health")
	target_hurtbox.hurtbox_owner_path = NodePath("..")
	target_hurtbox.collision_layer = 2
	target_hurtbox.collision_mask = 4
	target_hurtbox.add_child(shape.duplicate())
	target_body.add_child(target_hurtbox)
	world.add_child(target_body)
	target_health.configure(1000)


func add_wall(position_in_world: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = position_in_world
	var collision := CollisionShape2D.new()
	collision.shape = RectangleShape2D.new()
	collision.shape.size = size
	body.add_child(collision)
	var paint := Polygon2D.new()
	paint.color = Color("46566a")
	paint.polygon = PackedVector2Array([-size / 2, Vector2(size.x, -size.y) / 2, size / 2, Vector2(-size.x, size.y) / 2])
	body.add_child(paint)
	world.add_child(body)


func wait_for_phase(enemy: CharacterBody2D, phase: int) -> void:
	for tick in 180:
		if enemy.charge_phase == phase:
			return
		await frames(1)
	check(false, "Timed out waiting for charge phase %d (current %d)." % [phase, enemy.charge_phase])


func frames(count: int) -> void:
	for tick in count:
		await physics_frame
	await process_frame


func capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(filename + ".png")) == OK,
		"Saved " + filename)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
