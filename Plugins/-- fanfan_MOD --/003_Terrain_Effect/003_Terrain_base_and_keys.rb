class PokeBattle_Battle::Terrain_base < PokeBattle_Battle::Terrain
  def initialize(battle, duration = PokeBattle_Battle::Terrain::INFINITE_TERRAIN_DURATION)
    super
    @id   = :base
    @name = _INTL("Base")
  end
end

PokeBattle_Battle::Terrain.register(:base, {
  :special      => true,
  :trainer_name => [],
  :map_id       => [],
  :edge_type    => [],
  :description  => ""
})

=begin
    :add_move_second_type
    :begin_battle
    :block_berry
    :block_gem
    :block_heal
    :block_leftovers
    :end_terrain_battle
    :end_terrain_battler
    :end_terrain_battler_universal
    :end_of_move
    :end_of_move_universal
    :EOR_terrain_battle
    :EOR_terrain_battler
    :modify_accuracy
    :modify_damage
    :modify_move_base_type
    :modify_nature_power
    :modify_priority
    :modify_secret_power_effect
    :modify_speed
    :modify_speed_2
    :no_charging
    :set_terrain_battle
    :set_terrain_battler
    :set_terrain_battler_universal
    :spread_move_target
    :status_immunity
    :switch_in
    :tailwind_duration

    # to-do
    :block_move
    :no_recharging
    :change_effectiveness
    :block_weather
=end