extends TextureProgressBar


func _ready():
	
	SignalBus.connect("PLAYER_HEALTH_CHANGED",on_player_health_change)
	#var playerHealth = health;


func on_player_health_change(health):
	set_value_no_signal(health);
