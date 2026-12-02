;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 01: FILTER MAPPED PARTS + READ VOLUME
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Standalone prototype. Does not modify Part Filter or model properties.
;;; Includes hidden Parts and counts each encountered Part occurrence.
;;;
;;; Command: H871_PART_MASS_CALCULATOR_STAGE_01
;;; Output: H871_PART_MASS_CALCULATOR_STAGE_01.txt in user home directory.
;;;
;;; IMPORTANT:
;;; - Density mapping follows H871 Part Filter exact Instance + Base pair.
;;; - Density API multiplier is kept separate from Volume.
;;; - Volume unit must still be confirmed against Analysis > Part > Volume
;;;   using known geometry before enabling mass calculation.
;;; - Runtime traversal and occurrence behavior must be tested in Modeling 18.1.
;;; ============================================================================

(in-package :oli)

(defparameter *h871-pmc-s01-density-api-multiplier* 1000.0)
(defparameter *h871-pmc-s01-max-visited* 100000)

(defun h871-pmc-s01-name (obj)
  (or (sd-inq-obj-basename obj) "<NO NAME>"))

(defun h871-pmc-s01-path (obj)
  (or (sd-inq-obj-pathname obj) "<NO PATH>"))

(defun h871-pmc-s01-numeric-equal-p (a b)
  (and (numberp a) (numberp b)
       (<= (abs (- a b)) 0.0000001)))

(defun h871-pmc-s01-process-label (code)
  (or (cadr
        (find-if
          (lambda (entry)
            (h871-pmc-s01-numeric-equal-p code (car entry)))
          '((1 "CNC") (2 "KH") (3 "CG") (4 "COVER"))))
      "UNKNOWN"))

(defun h871-pmc-s01-material-label (code)
  (or (cadr
        (find-if
          (lambda (entry)
            (h871-pmc-s01-numeric-equal-p code (car entry)))
          '((6061 "A6061") (201 "SUS201") (304 "SUS304")
            (400 "SS400") (10 "POM") (20 "Bakelit")
            (30 "MC") (40 "MIKA") (50 "PU"))))
      "UNKNOWN"))

(defun h871-pmc-s01-known-process-p (code)
  (and (numberp code)
       (find-if
         (lambda (known) (h871-pmc-s01-numeric-equal-p code known))
         '(1 2 3 4))))

(defun h871-pmc-s01-known-material-p (code)
  (and (numberp code)
       (find-if
         (lambda (known) (h871-pmc-s01-numeric-equal-p code known))
         '(6061 201 304 400 10 20 30 40 50))))

(defun h871-pmc-s01-mapped-pair (part)
  ;; Match exactly the established Part Filter numeric pair.
  ;; The API values are normalized by the same multiplier as Part Filter.
  (let* ((raw-instance (sd-inq-part-density part :instance))
         (raw-base (sd-inq-part-density part :contents))
         (instance
           (when (numberp raw-instance)
             (/ raw-instance *h871-pmc-s01-density-api-multiplier*)))
         (base
           (when (numberp raw-base)
             (/ raw-base *h871-pmc-s01-density-api-multiplier*))))
    (when (and instance base
               (h871-pmc-s01-known-process-p instance)
               (h871-pmc-s01-known-material-p base))
      (list instance base))))

(defun h871-pmc-s01-read-volume (part)
  ;; Exact explicit-Part call copied from the user's working ADESIGN exporter.
  (sd-call-cmds
    (get_vol_prop :for_part :part part :volume)
    :failure nil))

(defun h871-pmc-s01-write-report
    (assembly mapped-rows unmapped-rows volume-failed visited stopped)
  (let ((report
          (merge-pathnames
            "H871_PART_MASS_CALCULATOR_STAGE_01.txt"
            (user-homedir-pathname))))
    (with-open-file
      (stream report
        :direction :output :if-exists :supersede :if-does-not-exist :create)
      (format stream "H871 PART MASS CALCULATOR - STAGE 01~%")
      (format stream "Target: Creo Elements/Direct Modeling 18.1~%")
      (format stream "Assembly: ~A~%" (h871-pmc-s01-path assembly))
      (format stream "Visibility scope: ALL Parts, including hidden~%")
      (format stream "Occurrence policy: each encountered Part occurrence counted separately~%")
      (format stream "Density API multiplier: ~A~%" *h871-pmc-s01-density-api-multiplier*)
      (format stream "Visited objects: ~D~%" visited)
      (format stream "Traversal stopped by safety limit: ~A~%" (if stopped "YES" "NO"))
      (format stream "~%MAPPED PART OCCURRENCES WITH VOLUME~%")
      (format stream "No. | Process-Material | Part | Instance | Volume raw | Volume candidate mm3 | Path~%")
      (dolist (row (reverse mapped-rows))
        (format stream "~D | ~A-~A | ~A | ~A | ~S | ~S | ~A~%"
          (getf row :index)
          (h871-pmc-s01-process-label (getf row :process))
          (h871-pmc-s01-material-label (getf row :material))
          (getf row :name)
          (getf row :occurrence)
          (getf row :volume)
          (getf row :volume)
          (getf row :path)))
      (format stream "~%UNMAPPED / INCOMPLETE DENSITY PARTS (not measured)~%")
      (dolist (row (reverse unmapped-rows))
        (format stream "Part: ~A | Instance density: ~S | Base density: ~S | Path: ~A~%"
          (getf row :name) (getf row :instance) (getf row :base) (getf row :path)))
      (format stream "~%VOLUME MEASUREMENT FAILURES~%")
      (dolist (row (reverse volume-failed))
        (format stream "Part: ~A | Pair: ~A-~A | Returned: ~S | Path: ~A~%"
          (getf row :name)
          (h871-pmc-s01-process-label (getf row :process))
          (h871-pmc-s01-material-label (getf row :material))
          (getf row :volume) (getf row :path)))
      (format stream "~%SUMMARY~%")
      (format stream "Visited objects: ~D~%" visited)
      (format stream "Mapped Part occurrences with valid Volume: ~D~%" (length mapped-rows))
      (format stream "Unmapped/incomplete Density occurrences: ~D~%" (length unmapped-rows))
      (format stream "Mapped occurrences with Volume failure: ~D~%" (length volume-failed))
      (format stream "Traversal safety limit reached: ~A~%" (if stopped "YES" "NO"))
      (format stream "~%NOTE: Volume values are raw GET_VOL_PROP returns. Confirm unit against a known solid and Analysis > Part > Volume before calculating mass.~%"))
    report))

(defun h871-pmc-s01-run (assembly)
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC: Please select a valid Assembly.")
    (return-from h871-pmc-s01-run nil))
  (unless (and (numberp *h871-pmc-s01-density-api-multiplier*)
               (> *h871-pmc-s01-density-api-multiplier* 0))
    (sd-display-error "H871 PMC: Invalid Density API multiplier.")
    (return-from h871-pmc-s01-run nil))
  (let ((stack (list assembly))
        (visited 0)
        (mapped-rows nil)
        (unmapped-rows nil)
        (volume-failed nil)
        (part-index 0)
        (stopped nil))
    ;; Iterative traversal avoids uncontrolled recursive calls.
    ;; No object/name/path deduplication: repeated occurrences remain countable.
    ;; There is deliberately no viewport/drawlist visibility filter.
    (loop while stack do
      (when (>= visited *h871-pmc-s01-max-visited*)
        (setf stopped t)
        (setf stack nil))
      (when stack
        (let ((obj (pop stack)))
          (incf visited)
          (when (sd-inq-part-p obj)
            (incf part-index)
            (let* ((raw-instance (sd-inq-part-density obj :instance))
                   (raw-base (sd-inq-part-density obj :contents))
                   (pair (h871-pmc-s01-mapped-pair obj)))
              (if pair
                  (let ((volume (h871-pmc-s01-read-volume obj)))
                    (if (and (numberp volume) (> volume 0))
                        (push
                          (list :index part-index
                                :name (h871-pmc-s01-name obj)
                                :path (h871-pmc-s01-path obj)
                                :occurrence part-index
                                :process (car pair)
                                :material (cadr pair)
                                :volume volume)
                          mapped-rows)
                      (push
                        (list :name (h871-pmc-s01-name obj)
                              :path (h871-pmc-s01-path obj)
                              :process (car pair)
                              :material (cadr pair)
                              :volume volume)
                        volume-failed)))
                (push
                  (list :name (h871-pmc-s01-name obj)
                        :path (h871-pmc-s01-path obj)
                        :instance raw-instance
                        :base raw-base)
                  unmapped-rows))))
          ;; Push each child occurrence. Do not deduplicate shared Part names.
          (dolist (child (sd-inq-obj-children obj))
            (push child stack)))))
    (let ((report
            (h871-pmc-s01-write-report
              assembly mapped-rows unmapped-rows volume-failed visited stopped)))
      (sd-display-message
        (format nil
          "H871 PMC Stage 01 complete.~%Mapped Parts with Volume: ~D~%Unmapped: ~D~%Volume failures: ~D~%Visited objects: ~D~%Report: ~A"
          (length mapped-rows) (length unmapped-rows)
          (length volume-failed) visited (namestring report)))
      (values (length mapped-rows) report))))

(sd-defdialog 'h871_part_mass_calculator_stage_01
  :dialog-title "H871 - PART MASS CALCULATOR / STAGE 01"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Select Assembly. All descendant Parts are scanned, including hidden Parts."))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-s01-run ASSEMBLY)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 01
;;; ============================================================================
