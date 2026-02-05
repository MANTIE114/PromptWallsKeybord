//
//  ContentView.swift
//  PromptWallsKeybord
//
//  Created by ManTie on 2026/2/5.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "keyboard")
                .imageScale(.large)
                .font(.system(size: 60))
                .foregroundStyle(.tint)
            
            Text("PromptWalls Keyboard")
                .font(.title)
                .bold()
            
            Text("To enable the keyboard:")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 10) {
                Text("1. Go to Settings > General > Keyboard")
                Text("2. Tap Keyboards > Add New Keyboard...")
                Text("3. Select 'PromptWallsKeybord'")
                Text("4. (Important) Add 'pinyin_dict.json' AND 'english_dict.json' to your Xcode Target's Build Phase > Copy Bundle Resources to enable full dictionaries.")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
            
            Divider()
            
            Text("Test Keyboard Here:")
                .font(.headline)
            
            TextField("Tap to type...", text: .constant(""))
                .textFieldStyle(.roundedBorder)
                .padding()
            
            Text("Then open any app and switch keyboards via the Globe icon 🌐.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
