package com.example.demo.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;

import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
import lombok.ToString;

@Entity
@Data
@ToString(exclude = "password")
@Table(name = "operator", uniqueConstraints = @UniqueConstraint(columnNames = {"email"}))
@AllArgsConstructor
@NoArgsConstructor
public class User {
	 @Id
	    @GeneratedValue(strategy = GenerationType.IDENTITY)
	    private Long id;
	 	
	   @NotBlank
	    private String username;

	    @Email
	    @Pattern(regexp = "^[\\w-\\.]+@cstech\\.ai$", message = "Email must be @cstech.ai")
	    private String email;
	    
	    @JsonProperty(access = JsonProperty.Access.WRITE_ONLY)
	    @NotBlank
	    private String password;

	    @Enumerated(EnumType.STRING)
	    private Role role;
	    private Integer age;

	    private String gender;
	    private String name;
}