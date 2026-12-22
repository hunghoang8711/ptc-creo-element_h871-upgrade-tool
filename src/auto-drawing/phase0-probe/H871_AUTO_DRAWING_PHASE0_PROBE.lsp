;;; H871 AUTO DRAWING - PHASE 0 PROBE v2 (read-only, Creo Elements/Direct Modeling 18.1)
;;; Không tạo/sửa model, không gọi lệnh vẽ. Evidence: E2 cho tới khi người dùng chạy và xác nhận.
;;; Chạy: kéo-thả file vào Modeling (LOAD), gõ h871_ad_probe vào User Input Line, bấm OK.
;;; Gửi lại nội dung file report cho tôi.

(defparameter *h871-ad-probe-report* "C:/Temp/H871_AUTO_DRAWING_PHASE0_REPORT.txt")

;; (package-name symbol-name) - tránh read-from-string với tên có package.
(defparameter *h871-ad-probe-targets*
  '(("OLI" "SD-EXECUTE-ANNOTATOR-COMMAND") ("OLI" "SD-PUT-BUFFER") ("OLI" "SD-CALL-CMDS")
    ("OLI" "SD-AM-CREATE-STANDARD-VIEW") ("OLI" "SD-AM-CREATE-SECTION-VIEW")
    ("OLI" "SD-SHOW-SETTING") ("OLI" "SD-INQ-PART-DENSITY")
    ("DOCU" "DOCU-REGISTER-FRAME") ("DOCU" "DOCU-REGISTER-TR-TYPE")
    ("DOCU" "DOCU-UPDATE-TR-GROUP") ("DOCU" "DOCU-GET-CURRENT-SHEET-NAME")
    ("DOCU" "DOCU_INQ_DRAWING_NUMBER_TEXT") ("DOCU" "DOCU_INQ_CURR_SHEET_SCALE_TEXT")
    ("DOCU" "AM_VIEW_ADD_COMP") ("DOCU" "DOCU-SHOW-DRAWING-DEFAULT-SETTINGS")))

;; Từ khóa dò bằng apropos (mọi package) để tìm API chưa biết tên.
(defparameter *h871-ad-probe-keywords*
  '("BOUND" "BBOX" "EXTENT" "MINMAX" "-BOX" "DOCU-CREATE" "SD-AM-" "DRAWING" "VIEW-DIR" "FRONT-DIR"))

(defun h871-ad-probe-status (pkg name)
  (let ((p (find-package pkg)))
    (cond ((null p) "NO-PACKAGE")
          (t (multiple-value-bind (sym where) (find-symbol name p)
               (cond ((null where) "NO-SYMBOL")
                     ((fboundp sym) (format nil "FBOUNDP (~A)" where))
                     (t (format nil "SYMBOL-ONLY (~A)" where))))))))

(defun h871-ad-probe-run ()
  (with-open-file (s *h871-ad-probe-report* :direction :output :if-exists :supersede)
    (format s "H871 AUTO DRAWING PHASE 0 PROBE v2~%~%== KNOWN TARGETS ==~%")
    (dolist (tg *h871-ad-probe-targets*)
      (format s "~A::~A : ~A~%" (first tg) (second tg)
              (h871-ad-probe-status (first tg) (second tg))))
    (format s "~%== APROPOS (function symbols only, max 60 per keyword) ==~%")
    (dolist (kw *h871-ad-probe-keywords*)
      (format s "~%-- ~A --~%" kw)
      (let ((n 0))
        (dolist (sym (ignore-errors (apropos-list kw)))
          (when (and (fboundp sym) (< n 60))
            (incf n)
            (format s "  ~S~%" sym)))))
    (format s "~%Report path: ~A~%" *h871-ad-probe-report*))
  *h871-ad-probe-report*)

(sd-defdialog 'h871_ad_probe
  :dialog-title "H871 - AUTO DRAWING / PHASE 0 PROBE v2"
  :variables
  '((info :value-type :display-only :title "Report"
          :initial-value "C:/Temp/H871_AUTO_DRAWING_PHASE0_REPORT.txt"))
  :ok-action '(h871-ad-probe-run))
