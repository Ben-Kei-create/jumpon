import Foundation
import SwiftUI
import Combine

/// ゲーム向けの近似物理モデル（教育用の厳密な軌道計算ではない）
@MainActor
class EnhancedPhysicsEngine: ObservableObject {
    @Published var altitude: Double = 0          // 現在の高度（メートル）
    @Published var velocity: Double = 0          // 速度（m/s）
    @Published var isGrounded: Bool = true       // 地面接地フラグ
    @Published var hasEscapedGravity: Bool = false  // モデル上の脱出速度到達
    
    private var lastUpdateTime: Date = Date()
    private var hitStopGeneration = UUID()
    private var timeScale: Double = 1.0          // ヒットストップ用
    
    // 物理定数
    let earthRadius: Double = 6.371e6            // 地球半径（m）
    let seaLevelGravity: Double = 9.80665        // 海面の標準重力（m/s²）
    let atmosphereScaleHeight: Double = 8500.0   // 大気のスケールハイト（m）
    
    // トランポリン設定
    var trampolineRestitution: Double = 0.80     // 反発係数
    
    func resetClock() { lastUpdateTime = Date() }

    func resetRun() {
        altitude = 0
        velocity = 0
        isGrounded = true
        hasEscapedGravity = false
        timeScale = 1
        hitStopGeneration = UUID()
        resetClock()
    }

    // MARK: - Physics Update
    
    func update() {
        let now = Date()
        var deltaTime = now.timeIntervalSince(lastUpdateTime)
        lastUpdateTime = now
        
        // タイムスケール適用（ヒットストップ用）
        deltaTime *= timeScale
        
        if !isGrounded {
            // 高度依存の重力加速度
            let g = calculateGravity(at: altitude)
            
            // 大気抵抗
            let drag = calculateDrag(at: altitude)
            
            // 速度更新
            velocity -= g * deltaTime
            velocity *= (1.0 - drag * deltaTime)
            
            // 高度更新
            altitude += velocity * deltaTime
            
            // 地面衝突判定
            if altitude <= 0 {
                handleGroundCollision()
            }
            
            // モデル上の脱出速度判定
            if !hasEscapedGravity && checkEscapeVelocity() {
                hasEscapedGravity = true
            }
        }
    }
    
    /// 高度に応じた重力加速度を計算（万有引力の法則）
    func calculateGravity(at altitude: Double) -> Double {
        let r = earthRadius + max(0, altitude)
        return seaLevelGravity * pow(earthRadius / r, 2)
    }
    
    /// 大気抵抗係数を計算
    func calculateDrag(at altitude: Double) -> Double {
        let density = exp(-max(0, altitude) / atmosphereScaleHeight)
        return density * 0.005  // 抵抗係数
    }
    
    /// 地面衝突処理
    private func handleGroundCollision() {
        altitude = 0
        
        // 反発速度計算
        let impactSpeed = abs(velocity)
        velocity = impactSpeed * trampolineRestitution
        
        // ヒットストップ
        triggerHitStop(impactForce: impactSpeed)
        
        // 停止判定
        if velocity < 0.1 {
            velocity = 0
            isGrounded = true
        }
    }
    
    /// ジャンプ（タップ時）
    func jump(power: Double = 1000.0) {
        if isGrounded {
            velocity = power
            isGrounded = false
            hasEscapedGravity = false  // リセット
        }
    }
    
    // MARK: - Hit Stop Effect
    
    func triggerHitStop(impactForce: Double) {
        let stopDuration = min(0.15, impactForce / 5000.0)
        
        // 時間をスロー化
        timeScale = 0.1
        
        let generation = UUID()
        hitStopGeneration = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + stopDuration) { [weak self] in
            guard let self, self.hitStopGeneration == generation else { return }
            self.timeScale = 1.0
        }
    }
    
    // MARK: - Escape Velocity Check
    
    /// 理想化したモデル上で脱出速度を超えているか
    func checkEscapeVelocity() -> Bool {
        let r = earthRadius + altitude
        let escapeVel = sqrt(2 * seaLevelGravity * earthRadius * earthRadius / r)
        return velocity >= escapeVel
    }
    
    /// モデル上の脱出速度を取得
    func getEscapeVelocity() -> Double {
        let r = earthRadius + altitude
        return sqrt(2 * seaLevelGravity * earthRadius * earthRadius / r)
    }
    
    /// 速度をkm/hで取得
    var velocityKmh: Double {
        velocity * 3.6
    }
    
    /// モデル上の脱出速度をkm/hで取得
    var escapeVelocityKmh: Double {
        getEscapeVelocity() * 3.6
    }
}
