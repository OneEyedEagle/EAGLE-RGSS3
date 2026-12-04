#==============================================================================
# ■ 文本注解框 by 老鹰（https://github.com/OneEyedEagle/EAGLE-RGSS3）
# ※ 本插件需要放置在【组件-通用方法汇总 by老鹰】与
#  【组件-位图绘制转义符文本 by老鹰】之下
#==============================================================================
$imported ||= {}
$imported["EAGLE-HelpDetailWindow"] = "1.0.2"
#=============================================================================
# - 2026.12.2.21 
#=============================================================================
# - 本插件新增了全局显示在屏幕上的注解文本框，可对文本中的词语进一步解释。
#=============================================================================

module HELP_DETAIL
#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
# ● 使用步骤A：预设注解
#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=

  DATA = {
    # "词语" => "详细帮助文本",
    "词语A" => "这是词语A的详细帮助文本。",
    "词语B" => "这是词语B的详细帮助文本，其中含有\\help[词语C]。",
    "词语C" => "更深层的帮助内容。"
  }
  
# 若忘记设置词语的详细帮助文本，将显示这个文本
TEXT_NO = "无帮助。"

# 词语实际显示的文本
#  其中 <key> 会替换成词语。
#  可以使用部分绘制相关的转义符，如 \ec[1] 改为1号颜色。
TEXT_SHOW_ORIG = "\ec[17]<key>\ec[0]"
#  本质就是把文本里的 \help[词语] 替换成了 \c[17]词语\c[0] 进行显示。 

# 文本显示在注解窗口里的排版
#  其中 <key> 会替换成词语，<help> 会替换成详细帮助文本。
#  可以使用部分绘制相关的转义符，如 \ec[1] 改为1号颜色。
TEXT_SHOW_WINDOW = "「\ec[17]<key>\ec[0]」<help>"

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
# ● 使用步骤B：在帮助文本中编写
#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
#
#  - 数据库 中的全部文本框，都可以编写以下转义符：
#
#       \help[词语]
#
#    当屏幕中有任一窗口绘制了该转义符时，都将出现按键提示UI。
#    此时按下 SHIFT键 即可显示全部 \help[词语] 的详细帮助。
#

#-------------------------------------------------------------
#  ※ 设置按键
#
# 显示详情的按键
# （默认按下 SHIFT 键打开注解窗）
def self.show_ui?
  Input.trigger?(:A)
end

# 隐藏详情的按键
# （当选项切换、角色切换、场景切换时，将自动移出已显示的详情。）
# （如果你想在其它时机清除已读取的数据，请自行调用 HELP_DETAIL.clear ）
# （如果你想在其它时机隐藏UI，请自行调用 HELP_DETAIL.hide ）
def self.hide_ui?
  Input.trigger?(:A)
end

#-------------------------------------------------------------
#  ※ 设置按键提示的UI
#
# 按键提示文本的字体大小
TEXT_UI_FONT_SIZE = 21

# 按键显示详情的提示文本
TEXT_SHOW_UI = "SHIFT - 查看详情"

# 生成提示按键显示详情的位图
def self.get_bitmap_show_ui
  b = Bitmap.new(180, 32)
  b.font.size = TEXT_UI_FONT_SIZE
  b.fill_rect(0, 0, b.width, b.height, Color.new(0,0,0,180))

  t = TEXT_SHOW_UI
  r = b.text_size(t)
  params = { :x0 => 12, :y0 => (b.height-r.height)/2 }
  d = Process_DrawTextEX.new(t, params, b)
  d.run

  return b
end

# 按键关闭详情的提示文本
TEXT_HIDE_UI = "SHIFT - 隐藏详情"

# 生成提示按键关闭详情的位图
def self.get_bitmap_hide_ui
  b = Bitmap.new(180, 32)
  b.font.size = TEXT_UI_FONT_SIZE
  b.fill_rect(0, 0, b.width, b.height, Color.new(0,0,0,180))

  t = TEXT_HIDE_UI
  r = b.text_size(t)
  params = { :x0 => 12, :y0 => (b.height-r.height)/2 }
  d = Process_DrawTextEX.new(t, params, b)
  d.run

  return b
end

# 设置按键提示UI的Z值
HELP_UI_Z = 500

# 设置按键提示UI的显示位置
def self.set_position_help_ui(s)
  x = 0
  y = 54
  return x, y
end

#-------------------------------------------------------------
#  ※ 设置显示注解的窗口
#
# 注解文本的字体大小
TEXT_WINDOW_FONT_SIZE = 21

# 设置注解窗口的皮肤图片
WINDOW_SKIN = "Window"

# 设置注解窗口的Z值
WINDOW_Z = 501

# 设置首个注解窗口的位置
#  （如果有多个注解，则会依次往下方堆叠。）
WINDOW_X0 = 12
WINDOW_Y0 = 96

# 设置注解窗口的最大宽度
#  （如果文字超出该宽度，会自动换行）
#  （该宽度不包括左右两侧的padding空白区域）
WINDOW_MAX_W = Graphics.width * 2 / 3

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
#                      - 设置结束，以下内容请不要修改！ -
#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
  
  # 初始化（在 Scene 里跟随初始化）
  def self.init 
    @help_keywords ||= []
    @help_detail_windows ||= []
    @sprite_hint ||= Sprite_HelpKeyHint.new
    @state ||= :wait
    @clear_count ||= 120
    @bind_obj = nil
    @flag_show = false
  end
  
  # 清空数据
  def self.clear
    @help_keywords.clear
  end
  
  # 存在需要显示的注解？
  def self.exist_keywords?
    !@help_keywords.empty? and show_detail?(@help_keywords[0][0])
  end
  # 指定窗口的文本详情可以显示？
  def self.show_detail?(obj)
    return false if obj == nil
    return false if obj.is_a?(Window) and (obj.disposed? or !obj.visible or obj.openness == 0)
    return false if obj.is_a?(Sprite) and (obj.disposed? or !obj.visible or obj.opacity == 0)
    return true
  end

  # 设置之后增加的注解的绑定对象（窗口或精灵）
  #  （若绑定对象隐藏或关闭，注解会自动删除）
  def self.bind_obj(obj)
    @bind_obj = obj
  end

  # 增加需要显示的注解
  def self.add(key, obj=nil)
    if @bind_obj and (@bind_obj.is_a?(Window) or @bind_obj.is_a?(Sprite))
      obj = @bind_obj 
    end
    @help_keywords << [obj, key]
  end
  # 删除指定的注释
  def self.delete(obj=nil)
    if obj
      @help_keywords.delete_if { |c| c[0] == obj }
    else
      clear
    end
  end

  # 更新（在 Scene 里跟随更新）
  def self.update 
    update_keywords
    update_ui
    show if @flag_show and @help_detail_windows.empty?
    case @state
    when :wait
      return @sprite_hint.move_out if !exist_keywords?
      @sprite_hint.change_bitmap(:show)
      @sprite_hint.move_in
      return if !show_ui?
      @sprite_hint.change_bitmap(:hide)
      @flag_show = true # 延迟处理：旧的完全移出，才能显示新的
    when :show
      hide if hide_ui?
    when :hide
      if @help_detail_windows and @help_detail_windows[-1] and @help_detail_windows[-1].finish?
        dispose
        @state = :wait
      end
    end
  end

  # 显示UI
  def self.show
    @flag_show = false
    @help_detail_windows = []
    @main_window = @help_keywords[0][0]
    keywords = @help_keywords.select{ |c| show_detail?(c[0]) }.collect { |c| c[1] }
    return if keywords.empty?
    
    y_offset = WINDOW_Y0
    wait = 0

    # 使用队列处理多级嵌套
    queue = keywords.map { |kw| [kw, 0] } # [词语, 层级]
    processed = {}

    until queue.empty?
      kw, level = queue.shift
      next if processed[kw]
      processed[kw] = true

      # 创建窗口
      win = Window_HelpDetail.new(kw, WINDOW_X0, y_offset, 1)
      win.z = WINDOW_Z
      win.move_in(wait)
      
      @help_detail_windows << win
      y_offset += win.height
      wait += 5

      # 将子窗口中的新词语加入队列（下一级）
      win.help_keywords.each do |sub_kw|
        queue << [sub_kw, level + 1] unless processed[sub_kw]
      end
    end
    @state = :show
  end

  # 隐藏UI
  def self.hide
    return unless @help_detail_windows
    wait = 0
    flag = false
    @help_detail_windows.each do |w|
      return if w.flag_out == true
      flag = true
      w.move_out(wait)
      wait += 10
    end
    @state = :hide if flag
  end
  
  # 自动清理关键词
  def self.update_keywords
    @clear_count -= 1
    return if @clear_count > 0
    @clear_count = 120
    @help_keywords.delete_if { |c| show_detail?(c[0]) == false }
  end
  
  # 更新UI
  def self.update_ui
    @help_detail_windows.each(&:update_move)
    @sprite_hint.update
  end

  # 释放UI
  def self.dispose
    return unless @help_detail_windows
    @help_detail_windows.each(&:dispose)
    @help_detail_windows = []
  end

  #--------------------------------------------------------------------------
  # ● 【计算】获取缓动函数的返回值
  #  x 为缓动函数的 当前时间/总时间 的比值（0~1之间小数）
  #  若使用了【组件-缓动函数 by老鹰】，则可以调用其中的缓动函数
  #--------------------------------------------------------------------------
  def self.ease_value(x)
    if $imported["EAGLE-EasingFunction"]
      return EasingFuction.call("easeInSine", x)
    end
    return 1 - 2**(-10 * x)
  end

#===============================================================================
# ○ 显示注解的窗口
#===============================================================================
class Window_HelpDetail < Window_Base
  attr_reader :help_keywords, :flag_update, :flag_out

  # 初始化
  def initialize(keyword,x,y,w)
    super(x, y, w, 64)
    self.windowskin = Cache.system(HELP_DETAIL::WINDOW_SKIN)
    self.back_opacity = 255
    @keyword = keyword
    @help_keywords = []
    refresh
    @flag_update = false
    @flag_out = false
  end
  
  # 已经完成？
  def finish?
    self.opacity == 0
  end

  # 刷新
  def refresh
    @help_keywords = []
    text = HELP_DETAIL::TEXT_SHOW_WINDOW.clone
    text.gsub!(/<key>/) { @keyword }
    text.gsub!(/<help>/) { HELP_DETAIL::DATA[@keyword] || HELP_DETAIL::TEXT_NO }
    if text
      text.scan(/\\help\[(.+?)\]/) { |m| @help_keywords << m[0] }
      t2 = HELP_DETAIL::TEXT_SHOW_ORIG.clone
      text = text.gsub(/\\help\[(.+?)\]/) { t2.gsub!(/<key>/){t} }
    end
    params = { :font_size => HELP_DETAIL::TEXT_WINDOW_FONT_SIZE,
      :w => HELP_DETAIL::WINDOW_MAX_W }
    d = Process_DrawTextEX.new(text,params)
    self.move(self.x, self.y, d.width+24, d.height+24)
    create_contents
    d.bind_bitmap(self.contents, true)
    d.run
    self.opacity = self.contents_opacity = 0
  end
  
  # 移入
  def move_in(t = 0)
    @flag_update = true
    @params_move = {}
    @params_move[:wait]  = t
    @params_move[:t]  = 20
    @params_move[:tc] = 0
    @params_move[:x0] = self.x
    @params_move[:dx] = 0
    @params_move[:y0] = self.y + 50
    @params_move[:dy] = -50
    @params_move[:opa] = 0
    @params_move[:dopa] = 255
  end
  
  # 移出
  def move_out(t = 0)
    @flag_update = true
    @flag_out = true
    @params_move = {}
    @params_move[:wait]  = t
    @params_move[:t]  = 12
    @params_move[:tc] = 0
    @params_move[:x0] = self.x
    @params_move[:dx] = 0
    @params_move[:y0] = self.y
    @params_move[:dy] = -50
    @params_move[:opa] = 255
    @params_move[:dopa] = -255
  end
  
  # 更新移动
  def update_move
    return if !@flag_update
    
    @params_move[:wait] -= 1
    return if @params_move[:wait] > 0
    @params_move[:wait] = 0
    
    c = @params_move[:tc]
    t = @params_move[:t]
    return @flag_update = false if c > t
    
    per = HELP_DETAIL.ease_value(c * 1.0 / t) 
    self.x = @params_move[:x0] + @params_move[:dx] * per
    self.y = @params_move[:y0] + @params_move[:dy] * per
    self.opacity = self.contents_opacity = @params_move[:opa] + @params_move[:dopa] * per
    
    @params_move[:tc] += 1
  end
end

#===============================================================================
# ○ 显示按键提示的精灵
#===============================================================================
class Sprite_HelpKeyHint < Sprite
  # 初始化
  def initialize
    super(nil)
    @state = :init
    @bitmap1 = HELP_DETAIL.get_bitmap_show_ui
    @bitmap2 = HELP_DETAIL.get_bitmap_hide_ui
    self.z = HELP_DETAIL::HELP_UI_Z
    @x0, @y0 = HELP_DETAIL.set_position_help_ui(self)
  end
  
  # 更换位图
  def change_bitmap(type)
    case type
    when :show
      self.bitmap = @bitmap1
    when :hide
      self.bitmap = @bitmap2
    else
      self.bitmap = nil
    end
  end
  
  # 移入
  def move_in
    return if @state == :move_in
    @state = :move_in
    @flag_update = true
    @params_move = {}
    @params_move[:t]  = 20
    @params_move[:tc] = 0
    @params_move[:x0] = @x0 - @bitmap1.width
    @params_move[:dx] = @bitmap1.width
    @params_move[:y0] = @y0
    @params_move[:dy] = 0
    update_move
  end
  
  # 移出
  def move_out
    return if @state == :move_out
    @state = :move_out
    @flag_update = true
    @params_move = {}
    @params_move[:t]  = 12
    @params_move[:tc] = 0
    @params_move[:x0] = @x0
    @params_move[:dx] = -@bitmap1.width
    @params_move[:y0] = @y0
    @params_move[:dy] = 0
    update_move
  end
  
  # 更新
  def update
    super
    update_move if self.bitmap and @flag_update
  end
  
  # 更新移动
  def update_move
    c = @params_move[:tc]
    t = @params_move[:t]
    return @flag_update = false if c > t
    
    per = HELP_DETAIL.ease_value(c * 1.0 / t) 
    self.x = @params_move[:x0] + @params_move[:dx] * per
    self.y = @params_move[:y0] + @params_move[:dy] * per
    
    @params_move[:tc] += 1
  end
end

end # end of HELP_DETAIL

#===============================================================================
# ○ Window_Base
#===============================================================================
class Window_Base
  # 绘制带有控制符的文本内容
  alias eagle_helpkey_draw_text_ex draw_text_ex
  def draw_text_ex(x, y, text)
    HELP_DETAIL.delete(self)
    eagle_helpkey_draw_text_ex(x, y, text)
  end
  
  # 控制符的处理
  alias eagle_helpkey_process_escape_character process_escape_character
  def process_escape_character(code, text, pos)
    if code.upcase == "HELP"
      t = obtain_escape_param_helpkey_str(text)
      HELP_DETAIL.add(t, self)
    else
      eagle_helpkey_process_escape_character(code, text, pos)
    end
  end

  # 获取控制符的参数（变量参数字符串形式）（这个方法会破坏原始数据）
  def obtain_escape_param_helpkey_str(text)
    t = ""; t2 = HELP_DETAIL::TEXT_SHOW_ORIG.clone
    text.sub!(/^\[(.+?)\]/i) { t = $1; t2.gsub!(/<key>/){t} }
    return t
  end
end

#===============================================================================
# ○ 兼容【组件-位图绘制转义符文本 by老鹰】
#  特别的，该类所使用的标识符不是对象本身，而是类名，
#    故如果需要删除添加的词语，则请用 HELP_DETAIL.delete(Process_DrawTextEX)
#  或者，可以在绘制前使用 HELP_DETAIL.bind_obj(obj) 设置全局绑定对象，
#    这样，也能和默认 draw_text_ex 一样，在窗口关闭时自动删除了。
#===============================================================================
class Process_DrawTextEX
  # 控制符的处理
  alias eagle_helpkey_process_escape_character process_escape_character
  def process_escape_character(code, text, pos)
    if code.upcase == "HELP"
      t = obtain_escape_param_helpkey_str(text)
      HELP_DETAIL.add(t,self.class) if pos[:flag_draw]
    else
      eagle_helpkey_process_escape_character(code, text, pos)
    end
  end

  # 获取控制符的参数（变量参数字符串形式）（这个方法会破坏原始数据）
  def obtain_escape_param_helpkey_str(text)
    t = ""; t2 = HELP_DETAIL::TEXT_SHOW_ORIG.clone
    text.sub!(/^\[(.+?)\]/i) { t = $1; t2.gsub!(/<key>/){t} }
    return t
  end
end

#===============================================================================
# ○ Window_Help
#===============================================================================
class Window_Help < Window_Base
  # 刷新
  alias eagle_helpkey_refresh refresh
  def refresh
    HELP_DETAIL.delete(self)
    HELP_DETAIL.hide
    eagle_helpkey_refresh
  end

  # 关闭窗口
  alias eagle_helpkey_close close
  def close
    HELP_DETAIL.hide
    eagle_helpkey_close
    self
  end

  # 隐藏窗口
  alias eagle_helpkey_hide hide
  def hide
    HELP_DETAIL.hide
    eagle_helpkey_hide
    self
  end
end

#===============================================================================
# ○ Scene_Base
#===============================================================================
class Scene_Base
  # 开始后处理
  alias eagle_helpkey_start start
  def start
    HELP_DETAIL.init
    HELP_DETAIL.clear
    eagle_helpkey_start
  end
  
  # 更新画面
  alias eagle_helpkey_update_basic update_basic
  def update_basic
    eagle_helpkey_update_basic
    HELP_DETAIL.update
  end
  
  # 结束前处理
  alias eagle_helpkey_pre_terminate pre_terminate
  def pre_terminate
    eagle_helpkey_pre_terminate
    HELP_DETAIL.hide
  end
end

#===============================================================================
# ○ Scene_MenuBase
#===============================================================================
class Scene_MenuBase < Scene_Base
  # 角色切换时
  alias eagle_helpkey_on_actor_change on_actor_change
  def on_actor_change
    HELP_DETAIL.clear
    HELP_DETAIL.hide
    eagle_helpkey_on_actor_change
  end
end
