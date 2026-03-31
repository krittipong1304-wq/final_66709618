<?php
include 'condb.php';

try {
    // การเชื่อมต่อฐานข้อมูลด้วย PDO
    $pdo = new PDO("mysql:host=$host;dbname=$dbname", $username, $password);
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    
    // ตรวจสอบว่ามีการส่งข้อมูลมาหรือไม่
    if ($_SERVER['REQUEST_METHOD'] == 'POST') {
        // รับค่าจาก Flutter (JSON)
        $data = json_decode(file_get_contents('php://input'), true);
        
        // รับค่าต่างๆ จาก Flutter
        $eq_name = $data['eq_name'];
        $detail = $data['detail'];
        $num = $data['num'];
        $image = $data['image'];

        // เตรียมคำสั่ง SQL
        $stmt = $pdo->prepare("INSERT INTO equipments (eq_name, detail, num, image) 
                               VALUES (:eq_name, :detail, :num, :image)");

        // ผูกค่าตัวแปรกับคำสั่ง SQL
        $stmt->bindParam(':eq_name', $eq_name);
        $stmt->bindParam(':detail', $detail);
        $stmt->bindParam(':num', $num);
        $stmt->bindParam(':image', $image);

        // รันคำสั่ง SQL
        if ($stmt->execute()) {
            echo json_encode(["status" => "success", "message" => "equipment added successfully"]);
        } else {
            echo json_encode(["status" => "error", "message" => "Failed to add equipment"]);
        }
    }
} catch (PDOException $e) {
    echo json_encode(["status" => "error", "message" => $e->getMessage()]);
}
?>
