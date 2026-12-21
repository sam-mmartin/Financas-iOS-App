//
//  AvisoDesfazerView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

struct AvisoDesfazer: Identifiable, Equatable {
    let id = UUID()
    let mensagem: String
    /// Devolve se desfez. `nil`: aviso só de texto, sem botão.
    let desfazer: (() -> Bool)?
    
    init(mensagem: String, desfazer: (() -> Bool)? = nil) {
        self.mensagem = mensagem
        self.desfazer = desfazer
    }
    
    static func == (a: Self, b: Self) -> Bool {
        a.id == b.id
    }
}

struct AvisoDesfazerView: View {
    let mensagem: String
    let desfazer: (() -> Void)?
    
    var body: some View {
        HStack {
            Text(mensagem)
            Spacer()
            
            if let desfazer {
                Button("Desfazer", action: desfazer)
                    .bold()
            }
        }
        .padding()
        .glassEffect(in: .capsule)
        .padding(.horizontal)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

private struct ModificadorAvisoDesfazer: ViewModifier {
    @Binding var aviso: AvisoDesfazer?

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private static let semDesfazer = "Não deu para desfazer: houve outra alteração depois."

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom) {
                if let aviso {
                    AvisoDesfazerView(mensagem: aviso.mensagem,
                                      desfazer: acao(de: aviso))
                }
            }
            .animation(.default, value: aviso)
            .task(id: aviso?.id) {
                guard let aviso else {
                    return
                }

                AccessibilityNotification.Announcement(aviso.mensagem).post()

                // Com o VoiceOver, chegar ao botão leva mais que 5 s.
                let prazo: Duration = voiceOver ? .seconds(20) : .seconds(5)

                guard (try? await Task.sleep(for: prazo)) != nil else {
                    return
                }

                self.aviso = nil
            }
    }

    private func acao(de aviso: AvisoDesfazer) -> (() -> Void)? {
        guard let desfazer = aviso.desfazer else {
            return nil
        }

        return {
            self.aviso = desfazer() ? nil : AvisoDesfazer(mensagem: Self.semDesfazer)
        }
    }
}

extension View {
    func avisoDesfazer(_ aviso: Binding<AvisoDesfazer?>) -> some View {
        modifier(ModificadorAvisoDesfazer(aviso: aviso))
    }
}
