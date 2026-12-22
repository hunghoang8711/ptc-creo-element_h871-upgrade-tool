;;; H871 AUTO DRAWING - PHASE 0 PROBE (read-only, Creo Elements/Direct Modeling 18.1)
;;; Chỉ kiểm tra symbol có định nghĩa (fboundp) và ghi report. Không tạo/sửa model, không gọi lệnh vẽ.
;;; Chạy: kéo-thả file vào Modeling để LOAD, gõ H871_AD_PROBE vào User Input Line.
;;; Evidence: E2 (chưa chạy thật) cho tới khi người dùng xác nhận.

(defparameter *h871-ad-probe-report* "C:/Temp/H871_AUTO_DRAWING_PHASE0_REPORT.txt")

(defparameter *h871-ad-probe-symbols*
  '("oli:sd-execute-annotator-command" "oli:sd-put-buffer" "oli:sd-call-cmds"
    "oli:sd-am-create-standard-view" "oli:sd-am-create-section-view"
    "oli:sd-show-setting" "docu::docu-register-frame"
    "docu::docu-register-migr-frame-standard-sizes"
    "docu::am_view_add_comp" "docu::am_view_rem_comp"
    "docu::docu-show-drawing-default-settings"))

(defun h871-ad-probe-run ()
  (with-open-file (s *h871-ad-probe-report* :direction :output :if-exists :supersede)
    (format s "H871 AUTO DRAWING PHASE 0 PROBE~%~%")
    (dolist (name *h871-ad-probe-symbols*)
      (let* ((sym (ignore-errors (read-from-string name)))
             (ok (and sym (symbolp sym) (fboundp sym))))
        (format s "~A : ~A~%" name (if ok "FBOUNDP" "NOT-DEFINED"))))
    (format s "~%Report path: ~A~%" *h871-ad-probe-report*))
  *h871-ad-probe-report*)

(sd-defdialog 'h871_ad_probe
  :dialog-title "H871 - AUTO DRAWING / PHASE 0 PROBE"
  :variables
  '((info :value-type :display-only :title "Report"
          :initial-value "C:/Temp/H871_AUTO_DRAWING_PHASE0_REPORT.txt"))
  :ok-action '(h871-ad-probe-run))
