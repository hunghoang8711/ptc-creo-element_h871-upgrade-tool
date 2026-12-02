;; H871 Part Mass Calculator - Volume API diagnostic
;; Target: Creo Elements/Direct Modeling 18.1
;; Status: diagnostic candidate only; GET_VOL_PROP is NOT yet verified in 18.1.
;; Run after loading this file:
;;   (h871-pmc-volume-test (sd-inq-curr-part))
;;
;; Test with a known solid Part. Do not run against an unsaved production model
;; as part of initial validation. This diagnostic does not modify model geometry.

(defun h871-pmc-volume-test (part)
  (let ((failed nil)
        (volume-result nil))
    (cond
      ((null part)
       (format t "~%H871 PMC VOLUME TEST: No Part object was supplied.")
       :no-part)
      ((not (sd-inq-part-p part))
       (format t "~%H871 PMC VOLUME TEST: Supplied object is not a Part.")
       :not-a-part)
      (t
       (setq volume-result
             (sd-call-cmds
               (get_vol_prop :for_part :part part :volume)
               :failure (setq failed t)))
       (format t "~%H871 PMC VOLUME TEST")
       (format t "~%Part: ~S" (sd-inq-obj-basename part))
       (format t "~%Failure flag: ~S" failed)
       (format t "~%Raw Volume return: ~S" volume-result)
       (format t "~%Return type: ~S"
               (if (null volume-result) nil (type-of volume-result)))
       (if failed :api-call-failed volume-result)))))

(defun h871-pmc-volume-test-current-part ()
  (h871-pmc-volume-test (sd-inq-curr-part)))

(format t "~%H871 PMC Volume API diagnostic loaded.")
