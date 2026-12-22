;;; H871 AUTO DRAWING - ENGINE PHASE 1 (E2 - chưa chạy trong Modeling 18.1)
;;; Logic thuần (không gọi API Modeling), portable Common Lisp. Đơn vị: mm.
;;; Có bản Python đối chiếu: ../tests/ref_engine.py

(defparameter *h871-ad-sheets*      ; (tên rộng cao)
  '(("A4" 297 210) ("A3" 420 297) ("A2" 594 420) ("A1" 841 594) ("A0" 1189 841)))
(defparameter *h871-ad-scales*      ; số = tỉ lệ (50 = 50:1, 0.5 = 1:2)
  '(50 20 10 5 2 1 0.5 0.2 0.1 0.05 0.02 0.01))
(defparameter *h871-ad-margin* 10)
(defparameter *h871-ad-titleblock-height* 40)
(defparameter *h871-ad-view-gap* 30)
(defparameter *h871-ad-min-scale* 0.5)  ; tối thiểu mong muốn 1:2

;; Vật liệu: Density Base (đã chia multiplier) -> tên. Giống Part Filter / Mass Calculator.
(defparameter *h871-ad-materials*
  '((6061 "A6061") (201 "SUS201") (304 "SUS304") (400 "SS400")
    (10 "POM") (20 "Bakelit") (30 "MC") (40 "MIKA") (50 "PU")))

(defun h871-ad-material-name (base-code)
  (or (and (numberp base-code)
           (cadr (find-if (lambda (x) (<= (abs (- base-code (car x))) 0.0000001))
                          *h871-ad-materials*)))
      "UNMAPPED"))

;; Kích thước bao (a b c) -> (a b c) sắp giảm dần.
(defun h871-ad-sort-dims (x y z)
  (sort (list x y z) #'>))

;; Front/Top/Left cho tấm nằm: Front = a x b? Dùng cấu hình :largest-face (a ngang, b dọc, c sâu).
;; Trả (W-front H-front depth). Phương án :longest-horizontal: a ngang, c dọc, b sâu.
(defun h871-ad-front-dims (x y z &optional (rule :largest-face))
  (destructuring-bind (a b c) (h871-ad-sort-dims x y z)
    (if (eq rule :longest-horizontal)
        (list a c b)
        (list a b c))))

;; Bố cục góc thứ ba: Top phía trên Front, Left bên cạnh Front.
;; Rộng = s*(W+D) + gap ; Cao = s*(H+D) + gap
(defun h871-ad-layout-size (w h d s)
  (list (+ (* s (+ w d)) *h871-ad-view-gap*)
        (+ (* s (+ h d)) *h871-ad-view-gap*)))

(defun h871-ad-fits-p (sheet w h d s)
  (let* ((sz (h871-ad-layout-size w h d s))
         (avail-w (- (second sheet) (* 2 *h871-ad-margin*)))
         (avail-h (- (third sheet) (* 2 *h871-ad-margin*) *h871-ad-titleblock-height*)))
    (and (<= (first sz) avail-w) (<= (second sz) avail-h))))

(defun h871-ad-best-scale (sheet w h d)
  (find-if (lambda (s) (h871-ad-fits-p sheet w h d s)) *h871-ad-scales*))

;; -> (sheet-name scale) hoặc (nil nil) nếu không khổ nào đạt tỉ lệ tối thiểu.
(defun h871-ad-choose-sheet (x y z &optional (rule :largest-face))
  (destructuring-bind (w h d) (h871-ad-front-dims x y z rule)
    (dolist (sh *h871-ad-sheets* (list nil nil))
      (let ((s (h871-ad-best-scale sh w h d)))
        (when (and s (>= s *h871-ad-min-scale*))
          (return (list (first sh) s)))))))

(defun h871-ad-scale-text (s)
  (if (>= s 1) (format nil "~D:1" (round s)) (format nil "1:~D" (round (/ 1 s)))))

;; Số bản vẽ: prefix + 4 chữ số. Bộ đếm lưu file (chỉ tăng sau khi tạo thành công).
(defparameter *h871-ad-counter-file* "C:/Temp/H871_AUTO_DRAWING_COUNTER.txt")
(defparameter *h871-ad-number-prefix* "H871-")

(defun h871-ad-read-counter ()
  (or (ignore-errors
        (with-open-file (s *h871-ad-counter-file* :direction :input :if-does-not-exist nil)
          (when s (let ((v (read s nil nil))) (and (integerp v) v)))))
      0))

(defun h871-ad-next-number ()
  (format nil "~A~4,'0D" *h871-ad-number-prefix* (1+ (h871-ad-read-counter))))

(defun h871-ad-commit-counter ()      ; gọi SAU khi bản vẽ tạo thành công
  (with-open-file (s *h871-ad-counter-file* :direction :output :if-exists :supersede)
    (format s "~D~%" (1+ (h871-ad-read-counter))))
  (h871-ad-read-counter))
