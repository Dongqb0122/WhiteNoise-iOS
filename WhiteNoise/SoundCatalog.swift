import SwiftUI

struct Sound: Identifiable, Hashable {
    let id: String          // "rain/heavy-rain"
    let name: String
    let icon: String
    let ext: String
    let categoryID: String

    var fileName: String { String(id.split(separator: "/").last ?? "") }
    var category: SoundCategory? { SoundCatalog.category(id: categoryID) }
    var color: Color { category?.color ?? .accentColor }
}

struct SoundCategory: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let color: Color
    let sounds: [Sound]

    static func == (l: SoundCategory, r: SoundCategory) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

enum SoundCatalog {
    private static func make(_ cat: String, _ items: [(String, String, String)], ext: String = "mp3") -> [Sound] {
        items.map { Sound(id: "\(cat)/\($0.0)", name: $0.1, icon: $0.2, ext: ext, categoryID: cat) }
    }

    static let categories: [SoundCategory] = [
        SoundCategory(id: "rain", name: "雨声", icon: "cloud.rain.fill", color: Color(red: 0.50, green: 0.72, blue: 0.89), sounds: make("rain", [
            ("light-rain", "小雨", "cloud.drizzle.fill"),
            ("heavy-rain", "大雨", "cloud.heavyrain.fill"),
            ("thunder", "雷声", "cloud.bolt.rain.fill"),
            ("rain-on-window", "窗外雨", "window.vertical.closed"),
            ("rain-on-car-roof", "车顶雨", "car.fill"),
            ("rain-on-umbrella", "伞上雨", "umbrella.fill"),
            ("rain-on-tent", "帐篷雨", "tent.fill"),
            ("rain-on-leaves", "叶上雨", "leaf.fill"),
        ])),
        SoundCategory(id: "nature", name: "自然", icon: "leaf.fill", color: Color(red: 0.50, green: 0.76, blue: 0.62), sounds: make("nature", [
            ("river", "河流", "water.waves"),
            ("waves", "海浪", "water.waves"),
            ("campfire", "篝火", "flame.fill"),
            ("wind", "风声", "wind"),
            ("howling-wind", "呼啸寒风", "tornado"),
            ("wind-in-trees", "林间风", "tree.fill"),
            ("waterfall", "瀑布", "drop.triangle.fill"),
            ("walk-in-snow", "雪中漫步", "snowflake"),
            ("walk-on-leaves", "踏叶而行", "leaf.arrow.triangle.circlepath"),
            ("walk-on-gravel", "碎石小径", "figure.walk"),
            ("droplets", "水滴", "drop.fill"),
            ("jungle", "丛林", "tree.circle.fill"),
        ])),
        SoundCategory(id: "animals", name: "动物", icon: "pawprint.fill", color: Color(red: 0.86, green: 0.68, blue: 0.46), sounds: make("animals", [
            ("birds", "鸟鸣", "bird.fill"),
            ("seagulls", "海鸥", "bird"),
            ("crickets", "蟋蟀", "ant.fill"),
            ("wolf", "狼嚎", "moon.fill"),
            ("owl", "猫头鹰", "moon.stars.fill"),
            ("frog", "蛙鸣", "pawprint.fill"),
            ("dog-barking", "犬吠", "dog.fill"),
            ("horse-gallop", "马蹄声", "figure.equestrian.sports"),
            ("cat-purring", "猫咪呼噜", "cat.fill"),
            ("crows", "乌鸦", "bird.circle.fill"),
            ("whale", "鲸歌", "fish.fill"),
            ("beehive", "蜂巢", "hexagon.fill"),
            ("woodpecker", "啄木鸟", "tree"),
            ("chickens", "鸡群", "sun.horizon.fill"),
            ("cows", "牛群", "pawprint"),
            ("sheep", "羊群", "cloud.fill"),
        ])),
        SoundCategory(id: "noise", name: "噪音", icon: "waveform", color: Color(red: 0.74, green: 0.77, blue: 0.82), sounds: make("noise", [
            ("white-noise", "白噪音", "waveform"),
            ("pink-noise", "粉红噪音", "waveform.path"),
            ("brown-noise", "棕色噪音", "waveform.path.ecg"),
        ], ext: "wav")),
        SoundCategory(id: "binaural", name: "双耳节拍", icon: "headphones", color: Color(red: 0.68, green: 0.66, blue: 0.85), sounds: make("binaural", [
            ("binaural-delta", "Delta 深睡", "moon.zzz.fill"),
            ("binaural-theta", "Theta 冥想", "sparkles"),
            ("binaural-alpha", "Alpha 放松", "brain.head.profile"),
            ("binaural-beta", "Beta 专注", "brain"),
            ("binaural-gamma", "Gamma 灵感", "bolt.fill"),
        ], ext: "wav")),
        SoundCategory(id: "places", name: "场所", icon: "building.2.fill", color: Color(red: 0.84, green: 0.74, blue: 0.52), sounds: make("places", [
            ("cafe", "咖啡馆", "cup.and.saucer.fill"),
            ("library", "图书馆", "books.vertical.fill"),
            ("office", "办公室", "building.2.fill"),
            ("restaurant", "餐厅", "fork.knife"),
            ("crowded-bar", "热闹酒吧", "wineglass.fill"),
            ("airport", "机场", "airplane.departure"),
            ("subway-station", "地铁站", "tram.fill"),
            ("supermarket", "超市", "cart.fill"),
            ("church", "教堂", "building.columns.fill"),
            ("temple", "寺庙", "building.columns"),
            ("night-village", "夜晚村庄", "house.fill"),
            ("underwater", "水下", "bubbles.and.sparkles.fill"),
            ("laundry-room", "洗衣房", "washer.fill"),
            ("laboratory", "实验室", "testtube.2"),
            ("construction-site", "工地", "hammer.fill"),
            ("carousel", "旋转木马", "sparkles"),
        ])),
        SoundCategory(id: "things", name: "物品", icon: "cube.fill", color: Color(red: 0.50, green: 0.76, blue: 0.75), sounds: make("things", [
            ("keyboard", "键盘", "keyboard.fill"),
            ("typewriter", "打字机", "keyboard"),
            ("clock", "时钟", "clock.fill"),
            ("ceiling-fan", "吊扇", "fan.fill"),
            ("wind-chimes", "风铃", "bell.and.waves.left.and.right.fill"),
            ("singing-bowl", "颂钵", "bell.fill"),
            ("boiling-water", "沸水", "mug.fill"),
            ("bubbles", "气泡", "bubbles.and.sparkles"),
            ("paper", "翻纸", "doc.text.fill"),
            ("vinyl-effect", "黑胶唱片", "opticaldisc.fill"),
            ("tuning-radio", "调频收音机", "radio.fill"),
            ("morse-code", "摩斯电码", "dot.radiowaves.left.and.right"),
            ("slide-projector", "幻灯机", "film.fill"),
            ("washing-machine", "洗衣机", "washer"),
            ("dryer", "烘干机", "dryer.fill"),
            ("windshield-wipers", "雨刮器", "windshield.front.and.wiper"),
        ])),
        SoundCategory(id: "transport", name: "交通", icon: "tram.fill", color: Color(red: 0.58, green: 0.68, blue: 0.86), sounds: make("transport", [
            ("train", "火车", "train.side.front.car"),
            ("inside-a-train", "车厢内", "train.side.middle.car"),
            ("airplane", "飞机客舱", "airplane"),
            ("sailboat", "帆船", "sailboat.fill"),
            ("rowing-boat", "划船", "oar.2.crossed"),
            ("submarine", "潜水艇", "ferry.fill"),
        ])),
        SoundCategory(id: "urban", name: "城市", icon: "building.fill", color: Color(red: 0.82, green: 0.59, blue: 0.65), sounds: make("urban", [
            ("busy-street", "繁忙街道", "figure.walk"),
            ("traffic", "车流", "car.2.fill"),
            ("highway", "高速公路", "road.lanes"),
            ("road", "公路", "car.fill"),
            ("crowd", "人群", "person.3.fill"),
            ("fireworks", "烟花", "sparkles"),
            ("ambulance-siren", "救护车", "cross.case.fill"),
        ])),
    ]

    static let allSounds: [Sound] = categories.flatMap(\.sounds)
    private static let index: [String: Sound] = Dictionary(uniqueKeysWithValues: allSounds.map { ($0.id, $0) })

    static func sound(id: String) -> Sound? { index[id] }
    static func category(id: String) -> SoundCategory? { categories.first { $0.id == id } }

    static func url(for sound: Sound) -> URL? {
        Bundle.main.url(forResource: sound.fileName, withExtension: sound.ext, subdirectory: "Sounds/\(sound.categoryID)")
    }
}
