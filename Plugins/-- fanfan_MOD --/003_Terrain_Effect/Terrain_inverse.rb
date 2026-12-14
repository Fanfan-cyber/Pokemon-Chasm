class PokeBattle_Battle::Terrain_inverse < PokeBattle_Battle::Terrain
  def initialize(battle, duration = PokeBattle_Battle::Terrain::INFINITE_TERRAIN_DURATION)
    super
    @id                 = :inverse
    @name               = _INTL("Inverse Terrain")
    @inverse_battle     = true
    @terrain_announcement = { :start    => _INTL("!trats elttaB"),
                            :contiune => _INTL(""),
                            :end      => _INTL("The terrain recovered to normal!") }
  end
end

PokeBattle_Battle::Terrain.register(:inverse, {
  :description  => <<-DESC
#-------------------- 反转场地 / Inverse Terrain [IF] --------------------#
# 属性克制发生反转
DESC
})