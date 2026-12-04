package com.example.demo.security;

import javax.crypto.Cipher;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import java.util.Base64;

public class AesDecrypt {
//// Static encryption key (32 bytes for AES-256 )
//    private static final byte[] KEY = new byte[]{
//            (byte)0xc0,(byte)0xb8,(byte)0xcf,(byte)0xa3,
//            (byte)0xcf,(byte)0xa3,(byte)0x1c,(byte)0x4f,
//            (byte)0xa6,(byte)0x25,(byte)0x0f,(byte)0xd2,
//            (byte)0x90,(byte)0xb0,(byte)0xde,(byte)0x04,
//            (byte)0x3a,(byte)0x46,(byte)0xf8,(byte)0x1f,
//            (byte)0x8c,(byte)0xf8,(byte)0x35,(byte)0x02,
//            (byte)0x8d,(byte)0x83,(byte)0xb7,(byte)0x92,
//            (byte)0x60,(byte)0xb1,(byte)0x2c,(byte)0xfe
//    };
// // Static initialization vector (IV) for CBC mode (16 bytes)
//    private static final byte[] IV = new byte[]{
//            (byte)0xe9,(byte)0x35,(byte)0xc3,(byte)0x09,
//            (byte)0xf7,(byte)0xa1,(byte)0x71,(byte)0xc2,
//            (byte)0xc9,(byte)0x9b,(byte)0x91,(byte)0x0f,
//            (byte)0x01,(byte)0x15,(byte)0x89,(byte)0x72
//    };
    
// Testing key 

    private static final byte[] KEY = new byte[]{
            (byte)221, (byte)43,  (byte)203, (byte)223,
            (byte)92,  (byte)205, (byte)197, (byte)29,
            (byte)233, (byte)224, (byte)44,  (byte)214,
            (byte)51,  (byte)246, (byte)176, (byte)1,
            (byte)76,  (byte)140, (byte)110, (byte)148,
            (byte)204, (byte)77,  (byte)223, (byte)168,
            (byte)253, (byte)116, (byte)131, (byte)79,
            (byte)93,  (byte)215, (byte)34,  (byte)157
    };

    // IV (16 bytes)
    private static final byte[] IV = new byte[]{
            (byte)90,  (byte)97,  (byte)192, (byte)76,
            (byte)114, (byte)95,  (byte)193, (byte)40,
            (byte)45,  (byte)136, (byte)160, (byte)34,
            (byte)149, (byte)35,  (byte)80,  (byte)144
    };
    
// encryption of data 
    public static String encrypt(String plainText) throws Exception {
        Cipher cipher = Cipher.getInstance("AES/CBC/PKCS5Padding");
        cipher.init(
                Cipher.ENCRYPT_MODE,
                new SecretKeySpec(KEY, "AES"),
                new IvParameterSpec(IV)
        );

        byte[] encrypted = cipher.doFinal(plainText.getBytes());
        return Base64.getEncoder().encodeToString(encrypted);
    }
    
// decryption of data 
    public static String decrypt(String encryptedBase64) throws Exception {
        byte[] encryptedBytes = Base64.getDecoder().decode(encryptedBase64);

        Cipher cipher = Cipher.getInstance("AES/CBC/PKCS5Padding");
        cipher.init(
                Cipher.DECRYPT_MODE,
                new SecretKeySpec(KEY, "AES"),
                new IvParameterSpec(IV)
        );

        return new String(cipher.doFinal(encryptedBytes));
    }
}
