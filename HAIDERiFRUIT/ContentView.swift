import SwiftUI
import AVFoundation

struct Contact: Identifiable {
    let id = UUID()
    let name: String
    let number: String
    let symbol: String
    let color: Color
}

final class CallTone: ObservableObject {
    private var engine: AVAudioEngine?
    private var oscillator: AVAudioSourceNode?
    private var phase: Double = 0
    private var isPlaying = false

    func start() {
        guard !isPlaying else { return }
        isPlaying = true
        let audioEngine = AVAudioEngine()
        let format = audioEngine.outputNode.inputFormat(forBus: 0)
        let sampleRate = format.sampleRate
        phase = 0
        let source = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let frequency = 425.0
            for frame in 0..<Int(frameCount) {
                let t = Double(frame) / sampleRate
                let pulse = (sin(2 * .pi * 2.0 * t) > -0.2) ? 0.10 : 0.0
                let sample = Float(sin(self.phase) * pulse)
                self.phase += 2 * .pi * frequency / sampleRate
                if self.phase > 2 * .pi { self.phase -= 2 * .pi }
                for buffer in buffers {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = sample
                }
            }
            return noErr
        }
        audioEngine.attach(source)
        audioEngine.connect(source, to: audioEngine.mainMixerNode, format: format)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            try audioEngine.start()
            engine = audioEngine
            oscillator = source
        } catch {
            isPlaying = false
        }
    }

    func stop() {
        engine?.stop()
        if let oscillator { engine?.detach(oscillator) }
        engine = nil
        oscillator = nil
        isPlaying = false
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var activeContact: Contact?
    @State private var callStatus = "CALLING..."
    @State private var callSeconds = 0
    @StateObject private var tone = CallTone()

    private let contacts = [
        Contact(name: "Michael", number: "555-0101", symbol: "person.fill", color: .blue),
        Contact(name: "Franklin", number: "555-0102", symbol: "car.fill", color: .green),
        Contact(name: "Trevor", number: "555-0103", symbol: "flame.fill", color: .orange),
        Contact(name: "Lamar", number: "555-0104", symbol: "figure.walk", color: .mint),
        Contact(name: "Lester", number: "555-0105", symbol: "eye.fill", color: .purple),
        Contact(name: "Amanda", number: "555-0106", symbol: "heart.fill", color: .pink),
        Contact(name: "Jimmy", number: "555-0107", symbol: "gamecontroller.fill", color: .indigo),
        Contact(name: "Tracey", number: "555-0108", symbol: "music.note", color: .cyan),
        Contact(name: "Ron", number: "555-0109", symbol: "airplane", color: .teal),
        Contact(name: "Wade", number: "555-0110", symbol: "person.fill", color: .brown),
        Contact(name: "Dave Norton", number: "555-0111", symbol: "building.2.fill", color: .gray),
        Contact(name: "Steve Haines", number: "555-0112", symbol: "star.fill", color: .yellow),
        Contact(name: "Devin Weston", number: "555-0113", symbol: "briefcase.fill", color: .white),
        Contact(name: "Simeon", number: "555-0114", symbol: "car.side.fill", color: .orange),
        Contact(name: "Tonya", number: "555-0115", symbol: "phone.fill", color: .pink),
        Contact(name: "Beverly", number: "555-0116", symbol: "camera.fill", color: .red)
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.07, green: 0.09, blue: 0.10), .black], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if let contact = activeContact {
                callScreen(contact)
            } else {
                phoneScreen
            }
        }
        .onDisappear { tone.stop() }
    }

    private var phoneScreen: some View {
        VStack(spacing: 0) {
            HStack {
                Text("iFruit").font(.system(size: 27, weight: .black, design: .rounded)).foregroundStyle(.white)
                Spacer()
                Image(systemName: "wifi").foregroundStyle(.white.opacity(0.8))
                Image(systemName: "battery.100").foregroundStyle(.green)
            }
            .padding(.horizontal, 22).padding(.top, 16).padding(.bottom, 18)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("CONTACTS").font(.system(size: 24, weight: .heavy, design: .rounded)).tracking(1.5)
                    Text("PHONE DIRECTORY").font(.system(size: 10, weight: .bold)).tracking(2).foregroundStyle(.gray)
                }
                Spacer()
                Image(systemName: "magnifyingglass")
                    .font(.title3).foregroundStyle(.white.opacity(0.8))
            }.padding(.horizontal, 22).padding(.bottom, 14)

            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(contacts) { contact in
                        Button {
                            startCall(contact)
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 9).fill(contact.color.opacity(0.20))
                                    Image(systemName: contact.symbol == "眼" ? "eye.fill" : contact.symbol)
                                        .font(.system(size: 19, weight: .semibold)).foregroundStyle(contact.color)
                                }.frame(width: 46, height: 46)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(contact.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                                    Text(contact.number).font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(.gray)
                                }
                                Spacer()
                                Image(systemName: "phone.fill").font(.system(size: 15)).foregroundStyle(Color(red: 0.55, green: 0.85, blue: 0.25))
                            }
                            .padding(.horizontal, 18).padding(.vertical, 11)
                            .background(Color.white.opacity(0.045))
                            .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal, 12)
            }

            HStack {
                tab("phone.fill", title: "Contacts", index: 0)
                tab("clock.fill", title: "Recents", index: 1)
                tab("globe", title: "Internet", index: 2)
                tab("gearshape.fill", title: "Settings", index: 3)
            }
            .padding(.top, 12).padding(.bottom, 10)
            .background(.black.opacity(0.65))
        }
    }

    private func tab(_ icon: String, title: String, index: Int) -> some View {
        Button { selectedTab = index } label: {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 17))
                Text(title).font(.system(size: 9, weight: .semibold))
            }.foregroundStyle(selectedTab == index ? Color(red: 0.62, green: 0.88, blue: 0.30) : .gray)
            .frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }

    private func startCall(_ contact: Contact) {
        activeContact = contact
        callStatus = "CALLING..."
        tone.start()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            guard activeContact?.id == contact.id else { return }
            tone.stop()
            callStatus = "CONNECTED"
        }
    }

    private func callScreen(_ contact: Contact) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("iFruit").font(.system(size: 25, weight: .black, design: .rounded))
                Spacer()
                Image(systemName: "battery.100").foregroundStyle(.green)
            }.padding(.horizontal, 24).padding(.top, 18)
            Spacer()
            ZStack {
                Circle().fill(contact.color.opacity(0.15)).frame(width: 132, height: 132)
                Image(systemName: contact.symbol == "眼" ? "eye.fill" : contact.symbol)
                    .font(.system(size: 48)).foregroundStyle(contact.color)
            }
            Text(contact.name).font(.system(size: 25, weight: .bold)).padding(.top, 24)
            Text(contact.number).font(.system(size: 15, design: .monospaced)).foregroundStyle(.gray).padding(.top, 7)
            Text(callStatus).font(.system(size: 12, weight: .bold)).tracking(3)
                .foregroundStyle(callStatus == "CONNECTED" ? .green : .white.opacity(0.75))
                .padding(.top, 26)
            Spacer()
            Button {
                tone.stop()
                activeContact = nil
            } label: {
                Image(systemName: "phone.down.fill")
                    .font(.system(size: 25, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 74, height: 74)
                    .background(Color.red, in: Circle())
            }.padding(.bottom, 58)
        }.foregroundStyle(.white)
    }
}
