#==============================================================================
# ■ 事件消息机制 by 老鹰（https://github.com/OneEyedEagle/EAGLE-RGSS3）
#==============================================================================
$imported ||= {}
$imported["EAGLE-EventMsg"] = "1.7.0"
#==============================================================================
# - 2026.12.12.18 新增绑定其它事件页的消息
#==============================================================================
# - 本插件新增消息机制，以直接触发事件中的指令
#-----------------------------------------------------------------------------
# ○ 定义：消息
#-----------------------------------------------------------------------------
#  1. 什么是事件消息？
#
#  → 消息是仿照QT Application中的触发器而设计的一种事件执行方式。
#    将事件看作一个对象，它有预设的不同内容，每个内容有自己唯一的名称，
#      当外部给它一个名称时，它会自己判定能不能对这个名称做出回应：
#      把这个名称和预设的内容的名称一一比较，如果有相同的就执行其内容。
#    这个“接受名称-自动执行内容”的过程就叫消息。
#    （在本插件中，统一使用字符串作为消息的名称。）
#
#--------------------------------------------------
#  2. 为什么需要事件消息？
#
#  → 在默认RGSS中，如果想让一些内容能够同步执行，就要放到并行事件内，
#      但并行事件是一个完整独立的事件，这也就意味着它要占用地图格子或公共事件，
#      对于只想同步执行一次的内容，又要占用开关、变量来全局控制并行事件的启停，
#      而且在编辑器中开启、关闭事件也非常繁琐，并行事件多了后更难以统一管理。
#
#  → 利用事件消息，就能把内容直接写在当前事件页的最底部：
#      利用 中止事件执行 指令防止这些内容被正常的事件逻辑执行，
#      利用 事件脚本 触发当前事件的对应消息，轻松开启同步执行。
#
#--------------------------------------------------
#  3. 消息有什么优势？
#
#  → 并行执行，不占用额外事件：每个事件可以同时执行任意个不同名称的消息。
#
#--------------------------------------------------
#  4. 消息有什么不足？
#
#  → 在当前地图上创建的事件解释器，
#     当发生场所移动时，消息将被强制终止，没执行到的内容都无法再继续了。
#
#--------------------------------------------------
#  5. 怎样在编辑器中设置消息？
#
#  → 首先了解事件消息的运行逻辑：
#
#    1) 在目标事件页（无视事件触发条件）中搜索内容为 LABEL 的标签；
#
#    2) 若找到，则继续查找在该标签后的第一个内容为 END 的标签；
#
#    3) 立即执行这两个标签中间的事件指令（若2)中未找到 END，则执行到事件结尾）；
#
#    4) 若1)中找到了标签，则调用消息后返回 true，否则返回 false ；
#
#  → 这样设置一个消息：
#
#   当前地图的 1 号事件的第 1 页的指令列表如下：
#    |- 显示文字：测试语句1
#    |- 中止事件执行
#    |- 标签：这是消息名称
#    |- 显示文字：测试语句2
#    |- 标签：END
#
#   其中便设置了名为“这是消息名称”的一个消息：
#     利用 $game_map.events[1].msg("这是消息名称") 即可触发它。
#
#   注意在标签前面增加了一个 中止事件执行 指令，
#     这是为了确保正常执行事件时，不会执行到后面的消息内容。
#

#-----------------------------------------------------------------------------
# ○ 利用事件脚本使用消息
#-----------------------------------------------------------------------------
# - 编写事件脚本 msg(LABEL, wait=false, eid=0, ps={})
#   来调用指定事件的当前页的 LABEL 消息。
#
#     其中 LABEL 为事件中的标签内容的字符串。
#                需要与 事件指令-标签 中所写的内容完全一致，包括前后空格。
#
#     其中 wait 传入true，则会等待消息结束，否则继续执行当前事件。
#
#     其中 eid 传入 0 时代表当前事件，否则为当前地图的 eid 号事件。
#
#     其中 ps 为扩展参数Hash，具体如下，可省略。
#
#        :player => Game_Character类对象（比如 $game_map.events[1]）
#                   若设置，将用该事件对象替换消息中全部事件指令的“玩家”。
#
# 【示例】
#
#   1号事件的当前页的指令列表如下
#    |- 显示文字：测试语句1
#    |- 中止事件执行
#    |- 标签：消息1
#    |- 显示文字：测试语句2
#    |- 标签：END
#    |- 标签：消息2
#    |- 显示文字：测试语句3
#    |- 标签：END
#
#    事件脚本：msg("消息1")
#      → 并行执行 消息1 中的内容，继续执行之后的事件指令
#
#    事件脚本：msg("消息1", true)
#      → 等待 消息1 执行完成，再继续执行之后的事件指令
#
#    事件脚本：msg("消息2", false, 2)
#      → 执行2号事件的 消息2 指令，同时继续执行之后的事件指令。
#        如果2号事件没有 消息2，则在控制台输出错误信息，事件不会终止。
#
#    事件脚本：msg("消息2", true, 2, {:player => $game_map.events[1]})
#      → 执行2号事件的 消息2 指令，等待完成，
#        且2号指令的 消息2 中全部事件指令的“玩家”将被替换为当前地图1号事件。
#
# 【注意】
#
#    1. 该调用是直接另开一个并行处理以执行新的消息，
#         当 wait 传入 false 时，当前事件依然会继续执行。
#
#    2. 如果当前已经在消息中了，则它的ps参数会拷贝一份。
#
#--------------------------------------------------
# 【消息中可用的事件脚本】
#
#    msg_player  → 获取消息触发时所绑定的 :player 对象，若没有，则返回player
#    player      → 等价于 $game_player
#    event       → 等价于 $game_map.events[@event_id]
#

#-----------------------------------------------------------------------------
# ○ 给事件传入消息
#-----------------------------------------------------------------------------
# - 对于 Game_Event 对象，调用它的 msg(LABEL[, cur_page, ps]) 方法，
#   将并行执行对应的消息内容，并返回是否找到 LABEL 消息。
#
#    其中 LABEL 为事件中的标签内容的字符串，
#               需要与 事件指令-标签 中所写的内容完全一致，包括前后空格。
#
#    其中 cur_page 为 false，则在全部事件页中搜索 LABEL 标签；
#                  为 true ，则只在当前事件页中搜索 LABEL 标签；
#                  可省略，默认 false 。
#
#    其中 ps 为扩展参数Hash，具体同上，可省略。
#
# 【示例】
#
#   当前地图的 1 号事件的某一页的指令如下：
#    |- 显示文字：测试语句1
#    |- 标签：A
#    |- 显示文字：测试语句2
#    |- 标签：END
#    |- 显示文字：测试语句3
#    |- 标签：B
#    |- 显示文字：测试语句4
#    |- 标签：END
#
#    → 正常执行该事件，将按序显示 测试语句1、测试语句2、测试语句3、测试语句4 。
#
#    → 若在另一事件中调用脚本 $game_map.events[1].msg("A")，则只显示 测试语句2 。
#
#    → 若在另一事件中调用脚本 $game_map.events[1].msg("B")，则只显示 测试语句4 。
#
# 【注意】
#
#   1. 若消息还未执行完，又再传入同一消息，将不重复执行，但msg方法返回 true 。
#
#   2. 事件触发了 暂时消除 后，其当前的全部消息都将终止执行。
#
#   3. 事件切换页面后，在当前页查找的全部消息将终止执行。
#
#--------------------------------------------------
# 【高级功能】
#-----------------------------
#   1. 重新执行当前消息。
#
#    - 当遇到内容为 RESTART 的标签指令时，将立即从头开始执行当前消息。
#      可放置于 END 标签指令前，用来制作循环执行的消息。
#
#    - 注意：中止事件处理依然能够强行结束消息。
#
#-----------------------------
#   2. 标签跳转功能扩展。
#
#    - 对于事件消息中的【标签跳转】指令，将在本消息的初始查找范围内尝试跳转。
#      如果执行消息时明确仅在当前页查找，那标签跳转也会在当前页内查找。
#
#      → 如果找到跳转的标签：
#          立即执行跳转后的消息内容，且丢弃之前消息的剩余指令。
#
#      → 如果未找到标签：
#          控制台输出报错，无视该跳转指令，继续执行之后的内容。
#
#-----------------------------
#   3. 能自动触发的特点消息。
#
#    - 本插件新增了一些特定名称的消息，能够自动并行执行。
#      如果没有设置对应标签的话，就无事发生。
#
#      → 事件生成时（进入地图时，若同时使用了【事件拷贝 by老鹰】，则为生成时），
#          自动触发一次【全部事件页】中【最小页号】的 “全局初始化” 消息，
#        等价于 event.msg("全局初始化", false) 。
#
#      → 事件页符合条件并显示时，
#          自动触发一次【当前事件页】中的“初始化”消息，
#        等价于 event.msg("初始化", true) 。
#
#
#      → 事件位置发生变化时，
#          自动触发一次【当前事件页】中的“位置变化”消息，
#        等价于 event.msg("位置变化", true) 。
#
#    - 注意：在调用前会先强制终止本事件已在执行的同名消息！
#
#-----------------------------
#   4. 带条件的消息跳转。
#
#    - 为了制作有限状态机，需要能够实时监测状态之间的切换。
#      本插件添加了这样的实时判定：
#        每帧更新前，判定是否发生跳转，
#        若条件达成，则终止当前消息，自动开始执行新消息。
#
#    - 利用事件脚本编写一个带条件的跳转：
#
#          msg_goto(LABEL, COND, V=1)
#
#      其中 LABEL 为需要跳转到的消息的标签名称（字符串），
#         与当前消息的搜索范围保持一致。
#
#      其中 COND 是 eval 后返回 true 则进行跳转的脚本判定内容（字符串），
#         可用 e 代表当前事件Game_Event，gp 代表 $game_player ，
#              s 代表开关组，v 代表变量组，es 代表 $game_map.events 。
#
#      其中 V 是优先级数字，当有多个条件达成时，最大数字的才发生跳转。
#
#      设置后，每帧都将判定是否符合跳转条件。
#
#    - 注意：每次发生跳转后，将清空全部的绑定，且丢弃旧消息的剩余指令。
#            对于状态机来说，每个状态的跳转都应该独立设计。
#
#-----------------------------
#   5. 消息的判定与控制。
#
#     event.msg?(LABEL=nil) 
#      → 当指定事件正在执行LABEL消息时，返回true 。
#        若 LABEL 传入 nil，任一消息正在执行，则返回 true 。
#
#     event.msg_fin(LABEL=nil)
#      → 强制终止某事件的指定消息。
#        若 LABEL 传入 nil，则终止全部消息。
#
#     event.msg_halt(LABEL=nil, t=nil)
#      → 暂时停止LABEL消息的执行，t为暂停的时长。
#        若 LABEL 传入 nil，则为事件的全部消息。
#        若 t 传入 nil，则为一直暂停，直至调用 msg_continue 。
#     注意：暂停的消息，依然被视作正在执行，即 msg? 判定返回 true。
#
#     event.msg_continue(LABEL=nil)
#      → 继续执行LABEL消息。
#        若 LABEL 传入 nil，则为事件的全部消息。
#
#-----------------------------
#   6. 定时触发的消息。
#
#    - 有一些消息想延后执行，但专门为了它去创建全局计时器很麻烦，
#      本插件新增了事件消息的计时器，在计时归零时，才执行指定的消息。
#
#         event.msg_time(LABEL, time[, cur_page])
#
#      其中 time 为帧数，如果传入的是秒数，请自己手动乘以60 （默认帧率）。
#
#    - 示例：
#
#         event.msg_time("跳跃", 120)  → 在 120帧（2秒）后触发“跳跃”消息
#
#-----------------------------
#   7. 直接使用其它事件页的消息。
#  （本功能需要前置【组件-通用方法汇总 by老鹰】）
#
#    - 多个事件可能有同样消息，但每个事件都复制粘贴一遍，不利用后续修改。
#      本插件新增了从指定事件查找消息、并拿来自己执行的功能。
#
#         event.msg_bind(LABEL, mid, eid, pid=0)
#
#      其中 mid 为地图编号（0代表当前地图，-1代表公共事件组）
#           eid 为事件编号
#           pid 为事件页编号（0代表满足出现条件的最大编号的事件页）
#
#    - 示例：
#
#         event.msg_bind("后退", 1,2,1)
#       → 让事件从1号地图的2号事件的1号事件页中查找“后退”消息。
#         当事件收到“后退”消息时，若自身未设置，将从中提取“后退”消息执行，
#           其中事件指令的 本事件 将替换为自身。
#
#-----------------------------
#   8. 消息内容中使用其它消息的指令。
#  （本功能需要前置【组件-通用方法汇总 by老鹰】）
#
#    - 在7.中能直接执行其它事件的消息，但有时可能还需要增减一些个性化内容，
#      本插件新增了在消息内容中添加其它事件的消息内容的功能。
#
#    - 在消息中，按以下格式新增一个标签：
#
#          名称(数字1,数字2,数字3)
#
#      其中 名称 替换为对应想要拷贝来的消息名称
#           数字1 为地图编号（0代表当前地图，-1代表公共事件组）
#           数字2 为事件编号
#           数字3 为事件页编号（0代表满足出现条件的最大编号的事件页）
#
#    - 注意：事件正常执行时，该标签无效，仅在消息执行时生效。
#
#    - 示例：
#
#   当前地图的 1 号事件的2号事件页的指令如下：
#    |- 显示文字：测试语句1
#    |- 标签：A
#    |- 显示文字：测试语句2
#    |- 标签：B(0,1,2)
#    |- 标签：END
#    |- 显示文字：测试语句3
#    |- 标签：B
#    |- 显示文字：测试语句4
#    |- 标签：END
#
#     则执行该事件的 msg("A") 时，将显示 测试语句2、测试语句4。
#

#-----------------------------------------------------------------------------
# ○ 使用地图的公共事件中预设的消息
#-----------------------------------------------------------------------------
# - 利用脚本调用公共事件中的消息
#
#      $game_map.msg_common(LABLE[, common_event, ps])
#
#    其中 LABEL 同上，与事件中的标签文本完全一致的字符串
#
#    其中 common_event 传入 0 ，将按序查询全部公共事件，并调用第一组匹配
#                      传入数组，将在数组范围内按序查询公共事件，并调用第一组匹配
#                      传入正整数，将在该ID的公共事件内查询
#                      可省略，默认传入 0
#
#    其中 ps 同上，可设置一些扩展参数
#
#    当成功查找到LABEL时，将返回 true 并立即执行；否则返回 false
#
# 【高级】
#
#    $game_map.msg?  → 当公共事件存在任意正在执行的消息时，返回true
#

#-----------------------------------------------------------------------------
# ○ 使用战斗的敌群事件中预设的消息
#-----------------------------------------------------------------------------
# - 利用脚本调用敌群事件中的消息
#
#      $game_troop.msg(LABEL[, cond_met, ps])
#
#    其中 LABEL 同上，与事件中的标签文本完全一致的字符串
#
#    其中 cond_met 传入 true 时，将只在满足条件的全部事件页中搜索
#                  传入 false 时，将在全部事件页中搜索
#                  可省略，默认传入 true
#
#    其中 ps 同上，可设置一些扩展参数
#
# 【注意】
#
#   1.消息的执行不受战斗系统的等待影响，因此消息中的显示对话可能会覆盖战斗对话
#   （如：技能释放后调用消息并显示文本，而此时敌人全灭，则可能会覆盖胜利结算的对话）
#
# 【高级】
#
#    $game_troop.msg?  → 当敌群存在任意正在执行的消息时，返回true
#
#==============================================================================

module EVENT_MSG
  #--------------------------------------------------------------------------
  # ●【常量】设置事件页自动执行的消息的标签名称
  #--------------------------------------------------------------------------
  PAGE_AUTO_INIT_GLOBAL = "全局初始化"
  PAGE_AUTO_INIT = "初始化"
  PAGE_AUTO_POS = "位置变化"
  #--------------------------------------------------------------------------
  # ●【常量】设置消息替换的标签正则
  #--------------------------------------------------------------------------
  LABEL_REPLACE = /^(.*?)\((\d+),(\d+),(\d+)\)/mi

  #--------------------------------------------------------------------------
  # ● 从指定指令数组中获取LABEL的指令数组
  #--------------------------------------------------------------------------
  def self.find_label_list(msg_label, lists)
    flag_find = false
    result_list = []
    lists.each do |list|
      list.each do |command|
        if command.code == 118
          label = command.parameters[0]
          if flag_find
            list_temp = find_label_list_from_params(label)
            result_list += list_temp if list_temp
            break if label == "END"
          else
            next flag_find = true if label == msg_label
          end
        end
        result_list.push(command) if flag_find
      end
      break if flag_find
    end
    return nil if result_list.empty?
    result_list.push( RPG::EventCommand.new )
    return result_list
  end

  # 查找对应消息的指令数组
  def self.find_label_list_from_params(params)
    return nil if !$imported["EAGLE-CommonMethods"]
    params =~ LABEL_REPLACE
    if $1
      page = EAGLE_COMMON.get_event_page($2.to_i, $3.to_i, $4.to_i)
      list = find_label_list($1, [page.list])
      list.pop if list[-1].code == 0 # 去除结尾的空指令
      return list
    end 
    return nil
  end

  # 生成消息数据
  def self.new_msg_data(ps)
    Data_EagleMsg.new(ps)
  end
  class Data_EagleMsg 
    def initialize(ps);  @ps = ps;  end 
    # 消息名称
    def label;   @ps[:label];  end
    # 保存原本的全部指令列表，用于跳转
    def lists;   @ps[:lists];  end 
    # 替换消息中事件指令的“玩家”
    def player;  @ps[:player]; end  
    # 参数复制给ps
    def copy_to(ps); ps[:player] = @ps[:player]; end 
  end

#==============================================================================
# ■ 注入用的实例方法
#==============================================================================
module INTO_CLASS
  # 初始化消息
  def msg_trigger_init
    @eagle_msg_cur_event_id ||= 0
    @eagle_interpreters ||= []
    @eagle_msg_lists = []  # 数据暂存，直接执行的话“初始化”标签就失效了
    @eagle_msg_bind = {} # "msg" => [mid, eid, pid] 绑定其它事件页的消息
  end

  # 绑定其它事件页的消息
  def msg_bind(sym, mid, eid, pid)
    @eagle_msg_bind[sym] = [mid, eid, pid]
  end

  # 新增一个待执行的消息
  def msg_trigger_call(params)
    list = EVENT_MSG.find_label_list(params[:label], params[:lists])
    if list == nil and $imported["EAGLE-CommonMethods"]
      if a = @eagle_msg_bind[params[:label]]
        page = EAGLE_COMMON.get_event_page(a[0], a[1], a[2])
        list = EVENT_MSG.find_label_list(params[:label], [page.list])
      end
    end
    return false if list == nil
    d = EVENT_MSG.new_msg_data(params)
    @eagle_msg_lists.push([list, d]) 
    return true
  end

  # 消息更新
  def msg_trigger_update
    @eagle_interpreters.each { |i| i.update }
    if ! @eagle_msg_lists.empty?
      list = @eagle_msg_lists.shift
      i = msg_get_valid_interpreter
      i.setup(list[0], @eagle_msg_cur_event_id, list[1])
    end
  end

  # 获取一个可用的解释器
  def msg_get_valid_interpreter
    @eagle_interpreters.each { |i| return i if !i.running? }
    i = Game_Interpreter_EagleMsg.new
    @eagle_interpreters.push(i)
    return i
  end

  # 当前正在执行消息？
  def msg?(label = nil)
    return true if label.nil? && @eagle_interpreters.any? { |i| i.running? }
    return true if !label.nil? && msg_trigger_running?(label.to_s)
    return false
  end

  # 当前正在执行指定消息？
  def msg_trigger_running?(label)
    @eagle_interpreters.any? { |i| i.running? && i.msg_label == label }
  end

  # 暂停执行消息
  def msg_halt(label = nil, t = nil)
    if label == nil
      @eagle_interpreters.each { |i| i.halt = true; i.halt_t = t }
    else
      inters = @eagle_interpreters.select { |i| label == i.msg_label }
      inters.each { |i| i.halt = true; i.halt_t = t }
    end
  end

  # 继续执行消息
  def msg_continue(label = nil)
    if label == nil
      @eagle_interpreters.each { |i| i.halt = false }
    else
      inters = @eagle_interpreters.select { |i| label == i.msg_label }
      inters.each { |i| i.halt = false }
    end
  end

  # 强制中止指定消息
  def msg_fin(label = nil)
    if label == nil
      @eagle_interpreters.each { |i| i.finish }
    else
      inters = @eagle_interpreters.select { |i| label == i.msg_label }
      inters.each { |i| i.finish }
    end
  end
  def msg_abort(label = nil); msg_fin(label); end
end # end of INTO_CLASS

#==============================================================================
# ■ Game_Interpreter_EagleMsg
#==============================================================================
class Game_Interpreter_EagleMsg < Game_Interpreter
  attr_accessor  :halt, :halt_t

  # 设置事件
  def setup(list, event_id = 0, data = nil)
    # list 是 消息标签 到 第一个END 之间的内容（还额外增加了一个空指令用于结束）
    @msg_data = data  # 当前执行的消息的数据
    @halt = false
    @halt_t = nil
    @gotos = []  # 绑定的消息跳转
    super(list, event_id)
  end

  # 当前执行的消息
  def msg_label
    return nil if @msg_data == nil 
    @msg_data.label
  end

  # 仅在一页事件页中查找？
  def lists_only_one?
    @msg_data.lists.size == 1
  end

  #--------------------------------------------------------------------------
  # ● 储存和读取
  #--------------------------------------------------------------------------
  def marshal_dump
    [@depth, @map_id, @event_id, @list, @index + 1, @branch,
     @msg_data, @halt, @halt_t, @gotos]
  end
  def marshal_load(obj)
    @depth, @map_id, @event_id, @list, @index, @branch, \
    @msg_data, @halt, @halt_t, @gotos = obj
    create_fiber
  end

  #--------------------------------------------------------------------------
  # ● 更新
  #--------------------------------------------------------------------------
  def update
    if @halt
      if @halt_t && @halt_t > 0
        @halt_t -= 1
        @halt = false if @halt_t == 0
      end
      return
    end
    check_goto
    super
  end

  # 执行
  def run
    loop do
      break if @list[@index] == nil
      execute_command
      @index += 1
    end
    Fiber.yield
    @fiber = nil
  end

  # 强制停止
  def finish
    @fiber = nil
  end
  
  #--------------------------------------------------------------------------
  # ● 添加标签
  #--------------------------------------------------------------------------
  def command_118
    super
    # 因为执行完成后还会自增1，所以此处需要在开头0的基础上再减1
    @index = -1 if @params[0] == 'RESTART'
  end
  #--------------------------------------------------------------------------
  # ● 转至标签
  #--------------------------------------------------------------------------
  def command_119
    label_name = @params[0]
    @eagle_index_before = @index
    super
    if @eagle_index_before != @index
      return
    end
    if @msg_data.lists  # 跳转到别的事件消息，同时覆盖当前的执行
      list = EVENT_MSG.find_label_list(label_name, @msg_data.lists)
      if list
        setup(list, @event_id, @msg_data)
      else  # 未找到，报错，并继续当前的执行
        p "【错误】在执行#{@map_id}号地图#{@event_id}号事件的标签跳转：#{label_name}时："
        p " - 未找到目标标签，无法进行事件消息的切换。"
        #@index = @list.size  # 中止事件处理
      end
    end
  end

  #--------------------------------------------------------------------------
  # ● 事件脚本-调用当前页的消息
  #--------------------------------------------------------------------------
  def msg(label, wait = false, eid = 0, ps = {})
    @msg_data.copy_to(ps)
    super(label, wait, eid, ps)
  end

  #--------------------------------------------------------------------------
  # ● 事件脚本-绑定跳转
  #--------------------------------------------------------------------------
  def msg_goto(*args)
    d = Data_EagleMsg_GOTO.new(*args)
    @gotos.push(d)
    # sort_by 默认由小到大排列
    @gotos = @gotos.sort_by { |e| -e.v }
  end

  # 检查跳转
  def check_goto
    @gotos.each do |d|
      next if eagle_eval(d.cond) != true
      list = EVENT_MSG.find_label_list(d.label, @msg_data.lists)
      if list
        setup(list, @event_id, @msg_data)
      end
    end
  end

  # 条件判定
  def eagle_eval(t)
    e = $game_map.events[@event_id]
    s = $game_switches; v = $game_variables
    es = $game_map.events
    gp = $game_player
    begin
      f = eval(t)
      return f == true
    rescue
      p $!
    end
    return false
  end

  # 缩写
  def get_character(param)
    if $game_party.in_battle
      nil
    elsif param < 0
      msg_player
    else
      events = same_map? ? $game_map.events : {}
      events[param > 0 ? param : @event_id]
    end
  end
  def msg_player
    return @msg_data.player if @msg_data && @msg_data.player
    return player
  end
  def player 
    $game_player
  end 
  def event 
    $game_map.events[@event_id]
  end 
end # end of Game_Interpreter_EagleMsg
#==============================================================================
# ■ Data_EagleMsg_GOTO
#==============================================================================
class Data_EagleMsg_GOTO
  attr_accessor  :label, :cond, :v
  def initialize(*args)
    @label = args[0]
    @cond = args[1] || "false"
    @v = args[2] || 1
  end
end
end # end of EVENT_MSG

#==============================================================================
# ■ Game_Troop
#==============================================================================
class Game_Troop < Game_Unit
  include EVENT_MSG::INTO_CLASS
  # 初始化
  alias eagle_event_msg_trigger_init initialize
  def initialize
    msg_trigger_init
    eagle_event_msg_trigger_init
  end

  # 新增消息
  def msg(label, cond_met = true, ps = {})
    return true if msg_trigger_running?(label)
    lists = []
    troop.pages.each do |page|
      if cond_met == true
        next unless conditions_met?(page)
      end
      lists.push(page.list)
    end
    ps[:label] = label
    ps[:lists] = lists
    return msg_trigger_call(ps)
  end

  # 更新
  alias eagle_event_msg_trigger_update update
  def update
    eagle_event_msg_trigger_update
    msg_trigger_update
  end
end
#==============================================================================
# ■ Game_Map
#==============================================================================
class Game_Map
  include EVENT_MSG::INTO_CLASS
  # 初始化
  alias eagle_event_msg_trigger_init initialize
  def initialize
    msg_trigger_init
    eagle_event_msg_trigger_init
  end

  # 新增消息
  def msg_common(label, common_event_id = 0, ps = {})
    return true if msg_trigger_running?(label)
    lists = []
    if common_event_id.is_a?(Array)
      common_event_id.each do |i|
        lists.push( $data_common_events[common_event_id].list )
      end
    elsif common_event_id == 0
      $data_common_events.each { |event| lists.push( event.list ) }
    else
      lists.push( $data_common_events[common_event_id].list )
    end
    ps[:label] = label
    ps[:lists] = lists
    return msg_trigger_call(ps)
  end

  # 更新事件
  alias eagle_event_msg_trigger_update_events update_events
  def update_events
    eagle_event_msg_trigger_update_events
    msg_trigger_update
  end
end
#==============================================================================
# ■ Game_Event
#==============================================================================
class Game_Event
  include EVENT_MSG::INTO_CLASS
  # 初始化对象
  def initialize(map_id, event)
    @map_id = map_id  # 为了能调用全局初始化，先存储实例变量
    @event = event
    @id = @event.id
    super()
    @id = @event.id  # 因为父类里初始化了@id，此处需要再赋值一次
    moveto(@event.x, @event.y)
    refresh
  end

  # 初始化私有成员变量
  alias eagle_event_msg_trigger_init_private_members init_private_members
  def init_private_members
    msg_trigger_init
    @eagle_msg_counts = {}  # msg => [count, cur_page]  # 倒计时归零时调用消息
    eagle_event_msg_trigger_init_private_members
    msg_fin(EVENT_MSG::PAGE_AUTO_INIT_GLOBAL)
    msg(EVENT_MSG::PAGE_AUTO_INIT_GLOBAL, false)
  end

  # 设置事件页
  alias eagle_event_msg_trigger_setup_page setup_page
  def setup_page(new_page)
    # 终止全部当前页的消息
    @eagle_interpreters.each { |i| i.finish if i.lists_only_one? }
    eagle_event_msg_trigger_setup_page(new_page)
    @eagle_msg_cur_event_id = @event.id
    msg_fin(EVENT_MSG::PAGE_AUTO_INIT)
    msg(EVENT_MSG::PAGE_AUTO_INIT, true)
  end

  # 新增消息
  def msg(label, cur_page = false, ps = {})
    return true if msg_trigger_running?(label)
    return false if cur_page && @page.nil?
    lists = (cur_page ? [@page.list] : @event.pages.collect { |e| e.list })
    ps[:label] = label
    ps[:lists] = lists
    return msg_trigger_call(ps)
  end

  # 新增定时消息
  def msg_time(label, time, cur_page = false)
    @eagle_msg_counts[label] = [time, cur_page]
  end

  #--------------------------------------------------------------------------
  # ● 更新
  #--------------------------------------------------------------------------
  alias eagle_event_msg_trigger_update update
  def update
    msg_trigger_update_position
    eagle_event_msg_trigger_update
    msg_trigger_update
    msg_trigger_update_time
    msg_trigger_update_finish
  end

  # 位置变动时的处理
  def msg_trigger_update_position
    if (@eagle_last_x && @eagle_last_x != @real_x) ||
       (@eagle_last_y && @eagle_last_y != @real_y)
      #msg_fin(EVENT_MSG::PAGE_AUTO_POS)  # 1帧内可能判定不完，别强行停止了
      msg(EVENT_MSG::PAGE_AUTO_POS, true)
    end
    @eagle_last_x = @real_x
    @eagle_last_y = @real_y
  end

  # 强制停止消息
  def msg_trigger_update_finish
    msg_fin(nil) if @erased
  end

  # 更新定时消息
  def msg_trigger_update_time
    @eagle_msg_counts.each { |sym, v|
      next if msg_trigger_running?(sym)
      if v[0] == 0
        msg(sym, v[1])
        @eagle_msg_counts.delete(sym)
      else
        @eagle_msg_counts[sym][0] -= 1
      end
    }
  end
end
#==============================================================================
# ■ Game_Interpreter
#==============================================================================
class Game_Interpreter
  # 事件脚本-调用当前页的消息
  def msg(label, wait = false, eid = 0, ps = {})
    if eid == 0
      e = $game_map.events[@event_id]
    else 
      e = $game_map.events[eid]
    end
    return if e == nil
    e.msg(label, true, ps)
    Fiber.yield
    Fiber.yield while e.msg?(label) if wait 
  end
  # 事件脚本-绑定跳转
  def msg_goto(*args)
  end
end
